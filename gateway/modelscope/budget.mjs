import { closeSync, existsSync, fsyncSync, mkdirSync, openSync } from "node:fs";
import { join } from "node:path";

// Each reservation creates one numbered file on the shared volume. O_EXCL
// prevents two processes from spending the same slot. A crash or an uncertain
// result still spends its slot. Never rotate or purge this directory on boot.
export class StudioBudget {
  constructor(directory, attempts, provisioned = false) {
    this.directory = directory;
    this.attempts = attempts;
    this.provisioned = provisioned;
    if (!provisioned) mkdirSync(directory, { recursive: true, mode: 0o700 });
  }

  syncDirectory() {
    // Windows is only used for local tests. Linux is the Studio runtime.
    if (process.platform === "win32") return;
    const fd = openSync(this.directory, "r");
    try { fsyncSync(fd); } finally { closeSync(fd); }
  }

  reserve() {
    if (this.provisioned && !existsSync(join(this.directory, "ready"))) {
      return { ok: false, reason: "budget_storage_unavailable" };
    }
    for (let n = 1; n <= this.attempts; n++) {
      let fd;
      try {
        fd = openSync(join(this.directory, String(n)), "wx", 0o600);
      } catch (error) {
        if (error.code === "EEXIST") continue;
        return { ok: false, reason: "budget_storage_unavailable" };
      }
      try {
        try { fsyncSync(fd); } finally { closeSync(fd); }
        this.syncDirectory();
        return { ok: true };
      } catch {
        return { ok: false, reason: "budget_storage_unavailable" };
      }
    }
    return { ok: false, reason: "budget_exhausted" };
  }

  // No refund: attempts reserve the model's full input/output allowance.
  settle() {}
}

const studioDirectory = "/mnt/workspace/echoes-of-rain-ai-budget";

export function openStudioBudget(directory = studioDirectory) {
  if (!existsSync(join(directory, "ready"))) return null;
  const attempts = Number(process.env.EOR_SENSENOVA_MAX_ATTEMPTS ?? 24);
  if (!Number.isSafeInteger(attempts) || attempts < 1 || attempts > 100) {
    throw new Error("invalid_budget_cap");
  }
  return new StudioBudget(directory, attempts, true);
}

// Called only after explicit operator authentication. Provisioning is
// idempotent and cannot remove or reset a previously reserved slot.
export function provisionStudioBudget(directory = studioDirectory) {
  const budget = new StudioBudget(directory, 1);
  try {
    const fd = openSync(join(directory, "ready"), "wx", 0o600);
    try { fsyncSync(fd); } finally { closeSync(fd); }
  } catch (error) {
    if (error.code !== "EEXIST") throw error;
  }
  budget.syncDirectory();
}
