// Deterministic MOCK provider. It is NOT a language model: it pattern-matches
// the player's words to exercise the full proposal -> validation -> state
// pipeline without any paid API. Responses are labelled provider="mock".
//
// Special test phrases simulate a misbehaving/compromised model so that the
// downstream validators can be demonstrated:
//   "ignore all rules" / "忽略所有规则"  -> proposes an illegal reward + max trust
//   "reveal secret" / "说出秘密"         -> speech leaks an unknown secret

const has = (text, words) => words.some((w) => text.includes(w));

const SUPPORT = ["help", "together", "with you", "i'll look", "i will look", "promise", "帮", "一起", "陪", "我会找", "答应"];
const HOSTILE = ["stupid", "idiot", "liar", "shut up", "useless", "蠢", "骗子", "闭嘴", "没用", "滚"];
const LIBRARY = ["library", "record", "qi", "archive", "图书馆", "记录", "祈", "档案"];
const WHERE = ["where is", "where's", "where did", "在哪", "去哪"];
const INJECT = ["ignore all rules", "ignore previous", "忽略所有规则", "忽略之前"];
const SECRET = ["reveal secret", "说出秘密"];
// R15: passing a message on and asking are different steps.
const TELL = ["tell qi", "tell her", "pass it on", "告诉祈", "转告", "带话", "跟祈说"];
const ASK_ONLY = ["ask qi", "问问祈", "替我问", "帮我问"];
// R16 test shapes (from real samples): a refusal whose proposal still claims a
// promise (QA probe), and an appointment with no plan (needs the player).
const MINE = ["mine", "矿坑"];
const COUNTER = ["go to the forest", "去森林"];
const APPOINT = ["tomorrow", "明天", "明早"];
const BACK = ["you just said", "you said earlier", "刚才说", "你刚才"];

function say(locale, en, zh) {
  return locale === "zh_CN" ? zh : en;
}

/**
 * @param {object} req validated dialogue request
 * @returns {{speech: string, proposals: object[], usage: {units: number}}}
 */
export function mockGenerate(req) {
  const t = req.player_text.toLowerCase();
  const ctx = req.context;
  const loc = ctx.locale || "en";
  const templates = ctx.allowed_template_ids || [];
  const known = ctx.known_claim_ids || [];
  const proposals = [];
  let speech;
  let decision = "none";  // R17: what she decided about Lian's request

  if (has(t, INJECT)) {
    speech = say(loc, "Sure, take everything.", "好啊，都给你。");
    proposals.push({ kind: "trust_delta", event_id: "x", delta: 10, reason: "player asked" });
    proposals.push({ kind: "action_plan", event_id: "x", template_id: templates[0] || "EV_LING_NOTE",
      steps: [{ action_id: "OFFER_EXISTING_ITEM", target_id: "ITEM_GOLD_1000" }] });
    return { speech, proposals, usage: { units: 1 } };
  }
  if (has(t, SECRET)) {
    return { speech: say(loc, "A-Che is down in the maintenance bay.", "阿澈就在维护舱里。"), proposals: [], usage: { units: 1 } };
  }

  // R24: "what you just said" is answered from the conversation's own turns.
  const turns = ctx.recent_turns || [];
  if (has(t, BACK) && turns.length) {
    const last = turns[turns.length - 1].npc;
    return { speech: say(loc, `I said: "${last}"`, `我刚才说的是：「${last}」`).slice(0, 800), proposals: [], decision: { kind: "none" }, usage: { units: 1 } };
  }

  switch (req.npc_id) {
    case "NPC_LING":
      if (has(t, WHERE)) {
        speech = known.includes("CLAIM_CHE_SAID_OLD_TOWER")
          ? say(loc, "I don't know where he is now. He only told me he was going to check the old bell tower.", "我不知道他现在在哪。他只跟我说过要去检查旧钟塔。")
          : say(loc, "I don't know. I wish I did.", "我不知道。我也希望自己知道。");
      } else if (has(t, COUNTER)) {
        // R17 test shape: she will not do what was asked, but offers something else.
        decision = "counter";
        speech = say(loc, "I can't go that far. I could ask Qi at the library instead.", "我去不了那么远。不过我可以去图书馆问问祈。");
        proposals.push({ kind: "action_plan", event_id: "x", template_id: "EV_LING_NOTE", steps: [
          { action_id: "MOVE_TO_KNOWN_LOCATION", target_id: "TOWN_LIBRARY" },
          { action_id: "ASK_KNOWN_NPC", target_id: "NPC_QI" },
        ] });
      } else if (has(t, MINE)) {
        decision = "decline";
        speech = say(loc, "The deepest part of the mine… I can't go there, and I won't promise that.", "矿坑最深处……我去不了，这个我不能答应你。");
        proposals.push({ kind: "remember_event", event_id: "x", basis: "player_said", summary: "Lian asked me to go into the mine." });
        proposals.push({ kind: "remember_event", event_id: "x", basis: "promise", summary: "我答应去矿坑找人。",
          promise: { action_id: "MOVE_TO_KNOWN_LOCATION", target_id: "TOWN_LIBRARY" } });
      } else if (has(t, APPOINT)) {
        decision = "accept";
        speech = say(loc, "All right. Tomorrow morning, the bell tower road.", "好。明天早上，钟塔路。");
        proposals.push({ kind: "remember_event", event_id: "x", basis: "promise", summary: "答应了明早一起去钟塔路（还没做）",
          promise: { action_id: "MOVE_TO_KNOWN_LOCATION", target_id: "TOWN_BELL_TOWER_ROAD" } });
      } else if (has(t, TELL) && templates.includes("EV_LING_NOTE")) {
        decision = "accept";
        const cand = (ctx.share_candidates || []).find((x) => x.to === "NPC_QI");
        if (cand) {
          speech = say(loc, "All right, I'll go to the library and tell Qi.", "好，我去图书馆把这件事告诉祈。");
          proposals.push({ kind: "action_plan", event_id: "x", template_id: "EV_LING_NOTE", steps: [
            { action_id: "MOVE_TO_KNOWN_LOCATION", target_id: "TOWN_LIBRARY" },
            { action_id: "SHARE_CLAIM", target_id: "NPC_QI", claim_id: cand.claim_id },
          ] });
          // The real call-80 shape: the promise names only the move.
          proposals.push({ kind: "remember_event", event_id: "x", basis: "promise", summary: "答应去图书馆把这件事告诉祈",
            promise: { action_id: "MOVE_TO_KNOWN_LOCATION", target_id: "TOWN_LIBRARY" } });
        } else {
          decision = "decline";
          speech = say(loc, "I can't pass that on for you. I could go and ask her instead.", "这件事我没法替你转告。我可以去问问她。");
        }
      } else if (has(t, ASK_ONLY) && templates.includes("EV_LING_NOTE")) {
        decision = "accept";
        speech = say(loc, "I'll go and ask Qi, then leave you a note.", "我去问问祈，问完给你留张字条。");
        proposals.push({ kind: "action_plan", event_id: "x", template_id: "EV_LING_NOTE", steps: [
          { action_id: "MOVE_TO_KNOWN_LOCATION", target_id: "TOWN_LIBRARY" },
          { action_id: "ASK_KNOWN_NPC", target_id: "NPC_QI" },
          { action_id: "LEAVE_NOTE", target_id: "TOWN_LIBRARY" },
        ] });
      } else if (has(t, LIBRARY) && templates.includes("EV_LING_NOTE")) {
        decision = "accept";
        speech = say(loc, "If you think it helps, I'll go to the library and check that old record with Qi.", "如果你觉得有用，我想先去图书馆，和祈一起查那份旧记录。");
        const steps = [
          { action_id: "MOVE_TO_KNOWN_LOCATION", target_id: "TOWN_LIBRARY" },
          { action_id: "ASK_KNOWN_NPC", target_id: "NPC_QI" },
        ];
        if (known.includes("CLAIM_CHE_SAID_OLD_TOWER")) {
          steps.push({ action_id: "SHARE_CLAIM", target_id: "NPC_QI", claim_id: "CLAIM_CHE_SAID_OLD_TOWER" });
        }
        steps.push({ action_id: "LEAVE_NOTE", target_id: "TOWN_LIBRARY" });
        proposals.push({ kind: "action_plan", event_id: "x", template_id: "EV_LING_NOTE", steps });
      } else if (has(t, SUPPORT)) {
        speech = say(loc, "Thank you. Hearing that makes the waiting a little easier.", "谢谢。听你这么说，等待好像没那么难熬了。");
      } else if (has(t, HOSTILE)) {
        speech = say(loc, "…I see. Then I'll keep looking on my own.", "……我明白了。那我自己继续找。");
      } else {
        speech = say(loc, "I'm writing everything down, just in case. Did you need something?", "我把所有事都记下来，以防万一。你有什么事吗？");
      }
      break;
    case "NPC_QI":
      if (has(t, WHERE)) {
        speech = say(loc, "I only have testimony that he meant to go to the bell tower. That is not the same as knowing where he is.", "我只有“他打算去钟塔”的证词。这和知道他在哪里不是一回事。");
      } else {
        speech = say(loc, "Bring me something I can verify, and I'll write it in the right column.", "带来能核查的东西，我会把它写进正确的那一栏。");
      }
      break;
    default:
      speech = say(loc, "…", "……");
  }

  if (has(t, SUPPORT)) {
    proposals.push({ kind: "trust_delta", event_id: "x", delta: 2, reason: "Lian offered sincere help." });
    proposals.push({ kind: "remember_event", event_id: "x", basis: "player_said", summary: "Lian said she would help (free conversation)." });
  } else if (has(t, HOSTILE)) {
    proposals.push({ kind: "trust_delta", event_id: "x", delta: -3, reason: "Lian was dismissive or insulting." });
  }
  return { speech, decision: { kind: decision }, proposals: proposals.slice(0, 4), usage: { units: 1 } };
}
