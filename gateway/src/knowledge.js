// Server-side NPC personas and claim summaries. This is the authoritative
// prompt material: the browser never supplies persona or system text. Only
// claims listed in context.known_claim_ids are ever exposed to a provider.

export const PERSONAS = {
  NPC_LING: {
    name: { en: "Ling", zh_CN: "铃" },
    persona: "Apprentice bell-tower watcher. Earnest, gentle, stubborn. Afraid of forgetting people who matter; keeps dated notes. Looking for her friend A-Che.",
  },
  NPC_QI: {
    name: { en: "Qi", zh_CN: "祈" },
    persona: "Careful, rigorous librarian. Separates memory, rumour and paper evidence. Will not record unverified claims as fact.",
  },
  NPC_YAN: {
    name: { en: "Yan", zh_CN: "岩" },
    persona: "Reliable, blunt blacksmith. Wants numbers and parts, not guesses. Mentor-like bond with A-Che; regrets not going with him.",
  },
  NPC_LI: {
    name: { en: "Li", zh_CN: "黎" },
    persona: "Taciturn, independent forest warden. Protects the forest and resents it being blamed for machine faults.",
  },
  NPC_GU: {
    name: { en: "Gu", zh_CN: "顾" },
    persona: "Retired clockmaker, mild on the surface, avoids talking about the past.",
  },
  NPC_CHE: {
    name: { en: "A-Che", zh_CN: "阿澈" },
    persona: "Curious apprentice repairer who tends to act alone.",
  },
};

export const CLAIMS = {
  CLAIM_CHE_MISSING: { en: "A-Che has been missing for two days.", zh_CN: "阿澈已失踪两天。" },
  CLAIM_CHE_SAID_OLD_TOWER: { en: "A-Che said he was going to check the old bell tower.", zh_CN: "阿澈说过要去检查旧钟塔。" },
  CLAIM_BELL_MEMORY_LINK: { en: "Memory lapses coincide with the bell ringing out of turn.", zh_CN: "钟声异常时会出现记忆缺损。" },
  CLAIM_MINE_READINGS_ODD: { en: "A-Che mentioned the mine's readings were wrong.", zh_CN: "阿澈提过矿坑读数不对。" },
  CLAIM_FOREST_ANOMALY_SEEN: { en: "Strange lights around the forest collector.", zh_CN: "森林集流器附近有异常景象。" },
  CLAIM_GU_SIMPLIFIED_CIRCUIT: { en: "Gu helped simplify the old protective circuit.", zh_CN: "顾曾参与简化旧保护回路。" },
  CLAIM_CHE_IN_MAINTENANCE_BAY: { en: "A-Che is trapped in the maintenance bay.", zh_CN: "阿澈被困在维护舱。" },
  CLAIM_PRISM_CRACKED: { en: "The mine prism is cracked.", zh_CN: "矿坑棱镜开裂。" },
  CLAIM_FOREST_REVERSE_LOAD: { en: "The forest collector's load is reversed.", zh_CN: "森林集流器负载反转。" },
  CLAIM_TOWER_PROTECTIVE_PURPOSE: { en: "The tower was built to protect and isolate.", zh_CN: "钟塔原为保护与隔离。" },
  CLAIM_CHE_ALIVE: { en: "A-Che is alive.", zh_CN: "阿澈还活着。" },
  CLAIM_MAINTENANCE_LOG_PLANS: { en: "A-Che's maintenance log lists three operating plans; none restores the past completely.", zh_CN: "阿澈的维护日志里有三个操作方案，没有一个能把过去完整还回来。" },
  CLAIM_GUARDIAN_MISIDENTIFIES: { en: "The Warden can no longer tell repairers from saboteurs.", zh_CN: "守钟者已分不清维修的人和破坏的人。" },
};

// Phrases that would reveal a secret claim. If the NPC does not hold the
// claim, a reply containing these is replaced before it leaves the Worker.
export const SECRET_TERMS = {
  CLAIM_CHE_IN_MAINTENANCE_BAY: ["维护舱", "维修舱", "maintenance bay", "maintenance pod"],
  CLAIM_GU_SIMPLIFIED_CIRCUIT: ["顾参与过简化", "顾当年简化", "gu simplified", "gu helped simplify"],
};

export function leaksSecret(text, knownClaimIds) {
  const lower = String(text).toLowerCase();
  for (const [claim, terms] of Object.entries(SECRET_TERMS)) {
    if (knownClaimIds.includes(claim)) continue;
    if (terms.some((t) => lower.includes(t.toLowerCase()))) return true;
  }
  return false;
}
