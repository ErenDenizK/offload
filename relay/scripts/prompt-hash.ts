// Prints the prompt hashes the relay must accept, built from the app's prompt files exactly as the app builds
// `system` and `tools` (ios/OffloadKit/Sources/OffloadKit/Agent.swift: `Agent.system(_:reminders:)`,
// `Agent.tools(reminders:)`, `messageBody`), for both languages and both states of `AgentConfig.reminders`.
// The app's default is reminders off (prompt version "...+no-reminders"); on is decision log §74.
// Run from relay/: `npm run prompt-hash`. Put the output into PROMPT_HASHES in wrangler.jsonc, keeping the hashes of
// app versions still in testers' hands, then deploy.

import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { promptHash } from "../src/relay.ts";

const PROMPTS = fileURLToPath(new URL("../../ios/OffloadKit/Sources/OffloadKit/Prompts/", import.meta.url));

export const LANGUAGES = ["Turkish", "English"] as const;

type Json = null | boolean | number | string | Json[] | { [k: string]: Json };
const isObject = (v: unknown): v is Record<string, Json> => !!v && typeof v === "object" && !Array.isArray(v);

/** Agent.system(_:reminders:): the file without its version line; without reminders, every line that starts with
 *  "- The app reminds him by itself" is dropped; then the language line. */
export function appSystemText(language: string, reminders: boolean): string {
  const raw = readFileSync(PROMPTS + "agent_system.txt", "utf8");
  // PromptFile.text: drop a first "version: ..." line.
  let text = raw.startsWith("version: ") && raw.includes("\n") ? raw.slice(raw.indexOf("\n") + 1) : raw;
  if (!reminders) {
    text = text.split("\n").filter((line) => !line.startsWith("- The app reminds him by itself")).join("\n");
  }
  return text + `\n\nLANGUAGE: write every line, question and ready answer in ${language}.`;
}

/** Agent.tools(reminders:): the file's tools; without reminders, two phrases of each description are shortened and
 *  remind_minutes and remind_said leave every input schema's properties and required list. */
export function appTools(reminders: boolean): Json {
  const file = JSON.parse(readFileSync(PROMPTS + "agent_tools.json", "utf8")) as Json;
  // PromptFile.json: the "tools" key of the file when it has one.
  const all = isObject(file) && "tools" in file ? file.tools : file;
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

/** `system` and `tools` as the app sends them for one language ("Turkish" or "English"); reminders off by default,
 *  as `AgentConfig()`. */
export function appPrompt(language: string, reminders = false): { system: unknown; tools: unknown } {
  return {
    system: [{ type: "text", text: appSystemText(language, reminders), cache_control: { type: "ephemeral" } }],
    tools: appTools(reminders),
  };
}

/** The four hashes, keyed like "Turkish, reminders off". */
export async function appPromptHashes(): Promise<Record<string, string>> {
  const out: Record<string, string> = {};
  for (const reminders of [false, true]) {
    for (const language of LANGUAGES) {
      const p = appPrompt(language, reminders);
      out[`${language}, reminders ${reminders ? "on" : "off"}`] = await promptHash(p.system, p.tools);
    }
  }
  return out;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const hashes = await appPromptHashes();
  for (const [variant, h] of Object.entries(hashes)) console.log(`${variant}: ${h}`);
  console.log(`\nPROMPT_HASHES: "${Object.values(hashes).join(",")}"`);
}
