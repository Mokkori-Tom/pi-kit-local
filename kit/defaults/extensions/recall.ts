/**
 * recall: 今の文脈から外れた会話の原文を引き直すツール（2026-12-18）
 * 対象: 同じセッションで圧縮により要約へ置き換わった部分、/tree で離れた分岐（印付き）、
 *       /fork・/clone 元の親セッション（印付き）。ほかのセッションは見ない。
 * query で探して id と抜粋を返し、id で 1 件を行番号付きで返す。
 */
import { Type } from "@earendil-works/pi-ai";
import { defineTool, type ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { existsSync, readFileSync } from "node:fs";

type Item = { id: string; where: string; who: string; text: string };

function blocksText(content: any): string {
	if (typeof content === "string") return content;
	if (!Array.isArray(content)) return "";
	const out: string[] = [];
	for (const b of content) {
		if (b?.type === "text") out.push(b.text);
		else if (b?.type === "toolCall") out.push(`[call ${b.name}] ${JSON.stringify(b.arguments)}`);
	}
	return out.join("\n");
}

function toItem(e: any, where: string): Item | undefined {
	if (e?.type === "message") {
		const m = e.message;
		if (m.role === "user") return { id: e.id, where, who: "user", text: blocksText(m.content) };
		if (m.role === "assistant") return { id: e.id, where, who: "assistant", text: blocksText(m.content) };
		if (m.role === "toolResult") return { id: e.id, where, who: `tool ${m.toolName}${m.isError ? " (error)" : ""}`, text: blocksText(m.content) };
		return undefined;
	}
	if (e?.type === "custom_message") return { id: e.id, where, who: `note ${e.customType}`, text: blocksText(e.content) };
	return undefined;
}

function collect(sm: any): Item[] {
	const inContext = new Set(sm.buildContextEntries().map((e: any) => e.id));
	const onBranch = new Set(sm.getBranch().map((e: any) => e.id));
	const items: Item[] = [];
	for (const e of sm.getEntries()) {
		if (inContext.has(e.id)) continue;
		const it = toItem(e, onBranch.has(e.id) ? "summarized" : "abandoned branch");
		if (it && it.text.trim()) items.push(it);
	}
	// 親セッション（fork/clone 元）をたどる
	let parent: string | undefined = sm.getHeader()?.parentSession;
	for (let depth = 0; parent && existsSync(parent) && depth < 5; depth++) {
		let next: string | undefined;
		for (const line of readFileSync(parent, "utf8").split("\n")) {
			if (!line.trim()) continue;
			let e: any;
			try { e = JSON.parse(line); } catch { continue; }
			if (e.type === "session") { next = e.parentSession; continue; }
			const it = toItem(e, `parent session ${depth + 1}`);
			if (it && it.text.trim()) items.push(it);
		}
		parent = next;
	}
	return items;
}

const clip = (s: string, n: number) => (s.length > n ? s.slice(0, n) + "…" : s);

const recallTool = defineTool({
	name: "recall",
	label: "Recall",
	description:
		"Look up original messages and tool outputs from earlier in this session that are no longer in your context " +
		"(replaced by a summary, or on an abandoned branch). Search with `query` (space-separated words, substring match, any language); " +
		"then read one entry in full with `id` (optionally from `line`).",
	promptSnippet: "Search and re-read earlier parts of this session that were summarized away",
	promptGuidelines: [
		"When earlier parts of this conversation were summarized and you need an exact detail from them (a value, ID, path, error line, or the user's instruction), use recall to look up the original instead of guessing or saying it is lost.",
		"Entries recall marks as 'abandoned branch' or 'parent session' are older work that may have been rejected; check before relying on them.",
	],
	parameters: Type.Object({
		query: Type.Optional(Type.String({ description: "Words to search for" })),
		id: Type.Optional(Type.String({ description: "Entry id from a previous recall search, to read in full" })),
		line: Type.Optional(Type.Number({ description: "With id: first line to show (default 1)" })),
	}),
	async execute(_id, params, _signal, _onUpdate, ctx) {
		const items = collect(ctx.sessionManager);
		const reply = (text: string) => ({ content: [{ type: "text" as const, text }], details: {} });
		if (items.length === 0) return reply("Nothing outside your current context: no part of this session has been summarized yet.");

		if (params.id) {
			const it = items.find((x) => x.id === params.id);
			if (!it) return reply(`No entry ${params.id}. Search with query first.`);
			const lines = it.text.split("\n");
			const start = Math.max(1, Math.floor(params.line ?? 1));
			const end = Math.min(lines.length, start + 199);
			const body = lines.slice(start - 1, end).map((l, i) => `${start + i}: ${clip(l, 400)}`).join("\n");
			const more = end < lines.length ? `\n… ${lines.length - end} more lines (use line=${end + 1})` : "";
			return reply(`[${it.id}] ${it.where} / ${it.who} (${lines.length} lines)\n${body}${more}`);
		}

		const terms = (params.query ?? "").toLowerCase().split(/\s+/).filter(Boolean);
		if (terms.length === 0) {
			const list = items.slice(0, 30).map((it) => `[${it.id}] ${it.where} / ${it.who}: ${clip(it.text.replace(/\s+/g, " "), 120)}`);
			return reply(`${items.length} entries outside your context (first 30):\n${list.join("\n")}`);
		}
		const hits: { it: Item; score: number; lines: string[] }[] = [];
		for (const it of items) {
			const low = it.text.toLowerCase();
			const score = terms.filter((t) => low.includes(t)).length;
			if (score === 0) continue;
			const lines = it.text.split("\n");
			const shown: string[] = [];
			lines.forEach((l, i) => {
				if (shown.length < 4 && terms.some((t) => l.toLowerCase().includes(t))) shown.push(`  ${i + 1}: ${clip(l.trim(), 200)}`);
			});
			hits.push({ it, score, lines: shown });
		}
		if (hits.length === 0) return reply(`No match for "${params.query}" in ${items.length} entries outside your context. Try other words.`);
		hits.sort((a, b) => b.score - a.score);
		const out = hits.slice(0, 8).map((h) => `[${h.it.id}] ${h.it.where} / ${h.it.who} (matched ${h.score}/${terms.length})\n${h.lines.join("\n")}`);
		return reply(`${hits.length} matching entries${hits.length > 8 ? " (top 8)" : ""}:\n${out.join("\n")}\nRead one in full with recall id=<id>.`);
	},
});

export default function (pi: ExtensionAPI) {
	pi.registerTool(recallTool);
}
