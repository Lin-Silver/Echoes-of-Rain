// Short-lived opaque bearer tokens: base64url(payload).base64url(HMAC-SHA256).
// The secret lives only in Worker Secrets (SESSION_SECRET). A token proves
// "this visitor passed session issuance recently", nothing about game state.

const enc = new TextEncoder();

function b64url(bytes) {
  let s = "";
  for (const b of new Uint8Array(bytes)) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function fromB64url(str) {
  const s = str.replace(/-/g, "+").replace(/_/g, "/");
  const bin = atob(s + "===".slice((s.length + 3) % 4));
  return Uint8Array.from(bin, (c) => c.charCodeAt(0));
}

async function hmacKey(secret) {
  return crypto.subtle.importKey("raw", enc.encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign", "verify"]);
}

export async function issueToken(secret, ttlSec, nowMs = Date.now()) {
  const sid = b64url(crypto.getRandomValues(new Uint8Array(12)));
  const payload = b64url(enc.encode(JSON.stringify({ sid, exp: Math.floor(nowMs / 1000) + ttlSec })));
  const sig = await crypto.subtle.sign("HMAC", await hmacKey(secret), enc.encode(payload));
  return { token: `${payload}.${b64url(sig)}`, sid };
}

/** Returns the session id, or null if invalid/expired. */
export async function verifyToken(secret, token, nowMs = Date.now()) {
  if (typeof token !== "string" || token.length > 512) return null;
  const parts = token.split(".");
  if (parts.length !== 2) return null;
  try {
    const ok = await crypto.subtle.verify("HMAC", await hmacKey(secret), fromB64url(parts[1]), enc.encode(parts[0]));
    if (!ok) return null;
    const data = JSON.parse(new TextDecoder().decode(fromB64url(parts[0])));
    if (typeof data.exp !== "number" || data.exp * 1000 < nowMs) return null;
    return typeof data.sid === "string" ? data.sid : null;
  } catch {
    return null;
  }
}
