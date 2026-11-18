// Minimal fetch() for the Node dev server that honours HTTPS_PROXY (an HTTP
// CONNECT tunnel, then TLS to the real host). Node 20's built-in fetch ignores
// proxy environment variables, so on a machine whose outbound HTTPS goes
// through a local proxy every upstream call would hang. Only used for the
// local real-provider run; the deployed Worker uses the platform fetch.

import http from "node:http";
import https from "node:https";
import tls from "node:tls";
import { Readable } from "node:stream";

export function makeProxyFetch(proxyUrl) {
  const proxy = new URL(proxyUrl);
  return function proxyFetch(url, opts = {}) {
    const target = new URL(url);
    return new Promise((resolve, reject) => {
      const signal = opts.signal;
      const abortErr = () => Object.assign(new Error("aborted"), { name: "AbortError" });
      if (signal?.aborted) return reject(abortErr());
      const connect = http.request({
        host: proxy.hostname, port: Number(proxy.port || 80), method: "CONNECT",
        path: `${target.hostname}:${target.port || 443}`, headers: { Host: `${target.hostname}:${target.port || 443}` },
      });
      let req;
      const onAbort = () => { connect.destroy(); req?.destroy(); reject(abortErr()); };
      signal?.addEventListener("abort", onAbort, { once: true });
      connect.on("connect", (res, socket) => {
        if (res.statusCode !== 200) {
          socket.destroy();
          return reject(new Error("proxy CONNECT " + res.statusCode));
        }
        const secure = tls.connect({ socket, servername: target.hostname });
        // A tunnel the proxy drops (before or after TLS) must fail THIS call,
        // never crash the gateway process: an unhandled socket 'error' did,
        // and left the budget's reserved attempt unsettled (Round 14).
        let body = null;
        const fail = (e) => {
          if (body) body.destroy(e);  // after the headers: error the body stream
          else reject(e);
          req?.destroy();
        };
        socket.on("error", fail);
        secure.on("error", fail);
        const headers = { ...(opts.headers || {}) };
        if (opts.body) headers["Content-Length"] = Buffer.byteLength(opts.body);  // no chunked bodies upstream
        req = https.request({
          host: target.hostname, path: target.pathname + target.search, method: opts.method || "GET",
          headers, createConnection: () => secure, agent: false,
        }, (r) => {
          body = r;
          // Streamed body (a web ReadableStream), so SSE arrives as it is sent.
          r.on("end", () => signal?.removeEventListener("abort", onAbort));
          const h = new Headers();
          for (const [k, v] of Object.entries(r.headers)) if (v !== undefined) h.set(k, Array.isArray(v) ? v.join(", ") : String(v));
          resolve(new Response(Readable.toWeb(r), { status: r.statusCode, headers: h }));
        });
        req.on("error", fail);
        if (opts.body) req.write(opts.body);
        req.end();
      });
      connect.on("error", reject);
      connect.end();
    });
  };
}
