// Prints the prompt hashes the relay must accept, built from the app's prompt files exactly as the app builds
// `system` and `tools` (ios/OffloadKit/Sources/OffloadKit/Agent.swift: `Agent.system`, `Agent.tools`, `messageBody`).
// Run from relay/: `npm run prompt-hash`. Put the output into PROMPT_HASHES in wrangler.jsonc, keeping the hashes of
// app versions still in testers' hands, then deploy.

import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { promptHash } from "../src/relay.ts";

const PROMPTS = fileURLToPath(new URL("../../ios/OffloadKit/Sources/OffloadKit/Prompts/", import.meta.url));

/** `system` and `tools` as the app sends them for one language ("Turkish" or "English"). */
export function appPrompt(language: string): { system: unknown; tools: unknown } {
  const raw = readFileSync(PROMPTS + "agent_system.txt", "utf8");
  // PromptFile.text: drop a first "version: ..." line.
  const text = raw.startsWith("version: ") && raw.includes("\n") ? raw.slice(raw.indexOf("\n") + 1) : raw;
  const file = JSON.parse(readFileSync(PROMPTS + "agent_tools.json", "utf8"));
  return {
    system: [
      {
        type: "text",
        text: text + `\n\nLANGUAGE: write every line, question and ready answer in ${language}.`,
        cache_control: { type: "ephemeral" },
      },
    ],
    // PromptFile.json: the "tools" key of the file when it has one.
    tools: file && typeof file === "object" && "tools" in file ? file.tools : file,
  };
}

export async function appPromptHashes(): Promise<Record<string, string>> {
  const out: Record<string, string> = {};
  for (const language of ["Turkish", "English"]) {
    const p = appPrompt(language);
    out[language] = await promptHash(p.system, p.tools);
  }
  return out;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const hashes = await appPromptHashes();
  for (const [language, h] of Object.entries(hashes)) console.log(`${language}: ${h}`);
  console.log(`\nPROMPT_HASHES: "${Object.values(hashes).join(",")}"`);
}
