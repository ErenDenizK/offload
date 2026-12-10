// Prints the prompt hashes the relay must accept, built from the app's prompt files exactly as the app builds
// `system` and `tools` (ios/OffloadKit/Sources/OffloadKit/Agent.swift: `Agent.system(_:reminders:)`,
// `Agent.tools(reminders:)`, `messageBody`), for both languages, both states of `AgentConfig.reminders`, both of
// `AgentConfig.memory` and both of `AgentConfig.relations`. The app's default is reminders off (prompt version
// "...+no-reminders"; on is decision log §74), memory off (on is decision log §90: the version gains
// "+memory-...+memory-tools-...") and relations off (on is decision log §93: "+relations-...+relations-tools-...").
// Run from relay/: `npm run prompt-hash`. Put the output into PROMPT_HASHES in wrangler.jsonc, keeping the hashes of
// app versions still in testers' hands, then deploy.

import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { promptHash } from "../src/relay.ts";

const PROMPTS = fileURLToPath(new URL("../../ios/OffloadKit/Sources/OffloadKit/Prompts/", import.meta.url));

export const LANGUAGES = ["Turkish", "English"] as const;

type Json = null | boolean | number | string | Json[] | { [k: string]: Json };
const isObject = (v: unknown): v is Record<string, Json> => !!v && typeof v === "object" && !Array.isArray(v);

/** PromptFile.text: a prompt file without its first "version: ..." line. */
function promptText(name: string): string {
  const raw = readFileSync(PROMPTS + name, "utf8");
  return raw.startsWith("version: ") && raw.includes("\n") ? raw.slice(raw.indexOf("\n") + 1) : raw;
}

/** Agent.system(_:reminders:memory:relations:): the file without its version line; without reminders, every line
 *  that starts with "- The app reminds him by itself" is dropped; with memory, a newline and the memory section
 *  follow; with relations, a newline and the order section; then the language line. */
export function appSystemText(language: string, reminders: boolean, memory = false, relations = false): string {
  let text = promptText("agent_system.txt");
  if (!reminders) {
    text = text.split("\n").filter((line) => !line.startsWith("- The app reminds him by itself")).join("\n");
  }
  if (memory) text += "\n" + promptText("agent_memory.txt");
  if (relations) text += "\n" + promptText("agent_relations.txt");
  return text + `\n\nLANGUAGE: write every line, question and ready answer in ${language}.`;
}

/** PromptFile.json: the "tools" key of a tools file when it has one. */
function promptTools(name: string): Json {
  const file = JSON.parse(readFileSync(PROMPTS + name, "utf8")) as Json;
  return isObject(file) && "tools" in file ? file.tools : file;
}

/** Agent.tools(reminders:memory:relations:): the file's tools; without reminders, two phrases of each description are
 *  shortened and remind_minutes and remind_said leave every input schema's properties and required list; with
 *  relations, the tools named in `agent_relations_tools.json` gain its fields (`after` on add and edit); with memory,
 *  `keep` and `forget` follow the rest. */
export function appTools(reminders: boolean, memory = false, relations = false): Json {
  let base = baseTools(reminders);
  const fields = relations ? promptTools("agent_relations_tools.json") : null;
  if (Array.isArray(base) && isObject(fields)) {
    base = base.map((tool) => {
      if (!isObject(tool) || typeof tool.name !== "string") return tool;
      const more = fields[tool.name];
      const schema = tool.input_schema;
      if (!isObject(more) || !isObject(schema) || !isObject(schema.properties)) return tool;
      return { ...tool, input_schema: { ...schema, properties: { ...schema.properties, ...more } } };
    });
  }
  const more = memory ? promptTools("agent_memory_tools.json") : null;
  return Array.isArray(base) && Array.isArray(more) ? [...base, ...more] : base;
}

function baseTools(reminders: boolean): Json {
  const all = promptTools("agent_tools.json");
  if (reminders || !Array.isArray(all)) return all;
  return all.map((tool) => {
    if (!isObject(tool)) return tool;
    const t = { ...tool };
    if (typeof t.description === "string") {
      t.description = t.description
        .replaceAll(", size, reminder.", ", size.")
        .replaceAll("minutes, remind_minutes or deadline", "minutes or deadline");
    }
    const schema = t.input_schema;
    if (isObject(schema) && isObject(schema.properties)) {
      const props = { ...schema.properties };
      delete props.remind_minutes;
      delete props.remind_said;
      const s: Record<string, Json> = { ...schema, properties: props };
      if (Array.isArray(schema.required)) s.required = schema.required.filter((r) => r !== "remind_minutes" && r !== "remind_said");
      t.input_schema = s;
    }
    return t;
  });
}

/** `system` and `tools` as the app sends them for one language ("Turkish" or "English"); reminders, memory and
 *  relations off by default, as `AgentConfig()`. */
export function appPrompt(language: string, reminders = false, memory = false, relations = false): { system: unknown; tools: unknown } {
  return {
    system: [{ type: "text", text: appSystemText(language, reminders, memory, relations), cache_control: { type: "ephemeral" } }],
    tools: appTools(reminders, memory, relations),
  };
}

/** The sixteen hashes. First the eight without relations, as before: the four without memory, keyed like "Turkish,
 *  reminders off", then the four with it, keyed like "Turkish, reminders off, memory on". Then the same eight with
 *  relations, each key ending in ", relations on". */
export async function appPromptHashes(): Promise<Record<string, string>> {
  const out: Record<string, string> = {};
  for (const relations of [false, true]) {
    for (const memory of [false, true]) {
      for (const reminders of [false, true]) {
        for (const language of LANGUAGES) {
          const p = appPrompt(language, reminders, memory, relations);
          const key = `${language}, reminders ${reminders ? "on" : "off"}${memory ? ", memory on" : ""}${relations ? ", relations on" : ""}`;
          out[key] = await promptHash(p.system, p.tools);
        }
      }
    }
  }
  return out;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const hashes = await appPromptHashes();
  for (const [variant, h] of Object.entries(hashes)) console.log(`${variant}: ${h}`);
  console.log(`\nPROMPT_HASHES: "${Object.values(hashes).join(",")}"`);
}
