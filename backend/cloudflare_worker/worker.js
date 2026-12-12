/**
 * Sabre Wulf Reimagined — Shared Global Leaderboard (Cloudflare Worker + KV)
 *
 * Endpoints:
 *   GET  /leaderboard?limit=10  -> { entries: [{ name, score, mode, pct, created_at }], is_global: true }
 *   POST /leaderboard           -> validates { name, score, mode, pct }, stores top 50 in KV, returns updated top 10
 */

const KV_KEY = "sabrewulf_leaderboard_v1";
const MAX_STORED = 50;

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type",
};

function jsonResponse(payload, status = 200) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { "Content-Type": "application/json", ...CORS_HEADERS },
  });
}

function sanitizeName(raw) {
  const cleaned = String(raw || "SABREMAN")
    .toUpperCase()
    .replace(/[^A-Z0-9 _-]/g, "")
    .trim()
    .slice(0, 12);
  return cleaned.length > 0 ? cleaned : "SABREMAN";
}

async function readBoard(env) {
  const raw = await env.LEADERBOARD_KV.get(KV_KEY, "json");
  return Array.isArray(raw) ? raw : [];
}

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    if (url.pathname !== "/leaderboard") {
      return jsonResponse({ error: "Not found" }, 404);
    }

    if (request.method === "GET") {
      const limit = Math.min(50, Math.max(1, Number(url.searchParams.get("limit") || 10)));
      const board = await readBoard(env);
      return jsonResponse({ entries: board.slice(0, limit), is_global: true });
    }

    if (request.method === "POST") {
      let body;
      try {
        body = await request.json();
      } catch {
        return jsonResponse({ error: "Invalid JSON" }, 400);
      }

      const score = Math.floor(Number(body.score || 0));
      if (!Number.isFinite(score) || score <= 0 || score > 9999999) {
        return jsonResponse({ error: "Invalid score" }, 400);
      }

      const entry = {
        name: sanitizeName(body.name),
        score,
        mode: body.mode === "84" ? "84" : "HD",
        pct: Math.min(100, Math.max(0, Math.round(Number(body.pct || 0) * 10) / 10)),
        created_at: new Date().toISOString(),
      };

      const board = await readBoard(env);
      board.push(entry);
      board.sort((a, b) => b.score - a.score || b.pct - a.pct);
      const trimmed = board.slice(0, MAX_STORED);
      await env.LEADERBOARD_KV.put(KV_KEY, JSON.stringify(trimmed));

      return jsonResponse({ ok: true, entries: trimmed.slice(0, 10), is_global: true }, 201);
    }

    return jsonResponse({ error: "Method not allowed" }, 405);
  },
};
