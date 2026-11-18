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

// Server-side copies of the registry facts the prompt needs (kept equal to
// game/data/world/registry.json by test/registry_sync.test.mjs). The Godot
// ProposalValidator remains the authority on what is actually allowed.
export const NPC_LOCATIONS = {
  NPC_LING: ["TOWN_NOTICE_BOARD", "TOWN_SQUARE", "TOWN_LIBRARY", "TOWN_BELL_TOWER_ROAD", "TOWER_FORECOURT", "TOWN_GATE"],
  NPC_QI: ["TOWN_LIBRARY", "TOWN_SQUARE", "TOWN_NOTICE_BOARD", "ARCHIVE_READING_ROOM"],
  NPC_YAN: ["TOWN_SMITHY", "TOWN_SQUARE", "MINE_CAMP"],
  NPC_LI: ["FOREST_ENTRANCE", "FOREST_BRIDGE", "FOREST_COLLECTOR", "TOWN_SQUARE"],
  NPC_GU: ["TOWN_SQUARE", "TOWN_LIBRARY", "TOWN_BELL_TOWER_ROAD"],
  NPC_CHE: ["TOWER_MAINTENANCE_BAY", "TOWER_WATCH_ROOM", "TOWER_FORECOURT", "TOWN_SQUARE", "TOWN_SMITHY", "TOWN_LIBRARY", "TOWN_BELL_TOWER_ROAD"],
};

export const LOCATION_NAMES = {
  TOWN_GATE: "镇门", TOWN_NOTICE_BOARD: "告示牌", TOWN_SQUARE: "镇广场", TOWN_LIBRARY: "图书馆", TOWN_SMITHY: "铁匠铺",
  TOWN_BELL_TOWER_ROAD: "钟塔路", FOREST_ENTRANCE: "森林入口", MINE_CAMP: "矿坑营地", TOWER_FORECOURT: "钟塔前庭",
  FOREST_BRIDGE: "断桥", FOREST_COLLECTOR: "集流器", ARCHIVE_READING_ROOM: "档案馆阅览室", TOWER_WATCH_ROOM: "值守间",
};

export const TEMPLATE_ACTIONS = {
  EV_LING_NOTE: ["MOVE_TO_KNOWN_LOCATION", "ASK_KNOWN_NPC", "LEAVE_NOTE", "SHARE_CLAIM", "REQUEST_PLAYER_HELP"],
  EV_LING_TRUST: ["LEAVE_NOTE", "REQUEST_PLAYER_HELP"],
  EV_QI_RECORD: ["MOVE_TO_KNOWN_LOCATION", "ASK_KNOWN_NPC", "LEAVE_NOTE", "SHARE_CLAIM"],
  EV_YAN_REPAIR: ["MOVE_TO_KNOWN_LOCATION", "ASK_KNOWN_NPC", "LEAVE_NOTE", "OFFER_EXISTING_ITEM", "SHARE_CLAIM"],
  EV_LI_PATROL: ["MOVE_TO_KNOWN_LOCATION", "LEAVE_NOTE", "ASK_KNOWN_NPC"],
  EV_GU_CONFESS: ["MOVE_TO_KNOWN_LOCATION", "ASK_KNOWN_NPC", "SHARE_CLAIM"],
  EV_CHE_REUNION: ["MOVE_TO_KNOWN_LOCATION", "ASK_KNOWN_NPC", "SHARE_CLAIM"],
  EV_FOREST_MINE: ["ASK_KNOWN_NPC", "SHARE_CLAIM", "REQUEST_PLAYER_HELP"],
  EV_TOWER_PREP: ["MOVE_TO_KNOWN_LOCATION", "OFFER_EXISTING_ITEM", "LEAVE_NOTE"],
  EV_PROMISE: ["MOVE_TO_KNOWN_LOCATION", "LEAVE_NOTE"],
};

// Prompt voice notes (zh-v2). Implementation proposal, pending writer review.
export const STYLE = {
  NPC_LING: {
    who: "钟塔见习守望人，认真、温和，有点倔。怕忘记重要的人，习惯把事情记下来、写上日期。正在找朋友阿澈。",
    voice: "说话温和直接，常提到“记下来”，担心阿澈时会停顿。不用网络用语。",
    samples: ["我先记下来，免得又忘了。", "阿澈……他从来不会不打招呼就走。", "这个我真的不知道，我不想乱说。"],
  },
  NPC_QI: {
    who: "图书馆管理员，冷静、严谨。把记忆、传闻和纸面记录分开；没有核实的说法不会写成事实。",
    voice: "措辞克制，常区分“记录上写着”和“这只是证词”。不寒暄太多。",
    samples: ["记录上只写到这里。", "这是证词，不是记录，我不会把它当事实。", "公开的部分可以给你看，其余的不行。"],
  },
};
