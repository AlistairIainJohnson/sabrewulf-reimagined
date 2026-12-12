/**
 * Sabre Wulf Reimagined — Shared Global Leaderboard (Cloudflare Worker + KV)
 *
 * Endpoints:
 *   GET    /leaderboard?limit=10  -> { entries: [{ name, score, mode, pct, created_at }], is_global: true }
 *   POST   /leaderboard           -> validates { name, score, mode, pct }, rate-limits by IP, stores top 50 in KV, returns updated top 10
 *   DELETE /leaderboard           -> admin-only (Bearer ADMIN_TOKEN): clears board or removes ?name=...&score=... entry
 */

const KV_KEY = "sabrewulf_leaderboard_v1";
const MAX_STORED = 50;
const MAX_SCORE = 999999;
const RATE_LIMIT_WINDOW_SEC = 60;
const RATE_LIMIT_MAX_POSTS = 5;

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

async function checkRateLimit(request, env) {
  const ip = request.headers.get("CF-Connecting-IP") || "unknown";
  const key = `rl:${ip}`;
  const current = Number(await env.LEADERBOARD_KV.get(key)) || 0;
  if (current >= RATE_LIMIT_MAX_POSTS) {
    return false;
  }
  await env.LEADERBOARD_KV.put(key, String(current + 1), { expirationTtl: RATE_LIMIT_WINDOW_SEC });
  return true;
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
      const allowed = await checkRateLimit(request, env);
      if (!allowed) {
        return jsonResponse({ error: "Rate limit exceeded" }, 429);
      }

      let body;
      try {
        body = await request.json();
      } catch {
        return jsonResponse({ error: "Invalid JSON" }, 400);
      }

      const rawScore = Number(body.score);
      const score = Math.floor(rawScore);
      if (!Number.isFinite(rawScore) || score <= 0 || score > MAX_SCORE) {
        return jsonResponse({ error: "Invalid score" }, 400);
      }

      const rawPct = Number(body.pct ?? 0);
      if (!Number.isFinite(rawPct)) {
        return jsonResponse({ error: "Invalid pct" }, 400);
      }

      const entry = {
        name: sanitizeName(body.name),
        score,
        mode: body.mode === "84" ? "84" : "HD",
        pct: Math.min(100, Math.max(0, Math.round(rawPct * 10) / 10)),
        created_at: new Date().toISOString(),
      };

      const board = await readBoard(env);
      board.push(entry);
      board.sort((a, b) => b.score - a.score || b.pct - a.pct);
      const trimmed = board.slice(0, MAX_STORED);
      await env.LEADERBOARD_KV.put(KV_KEY, JSON.stringify(trimmed));

      return jsonResponse({ ok: true, entries: trimmed.slice(0, 10), is_global: true }, 201);
    }

    if (request.method === "DELETE") {
      if (!env.ADMIN_TOKEN) {
        return jsonResponse({ error: "Admin token not configured" }, 501);
      }
      const auth = request.headers.get("Authorization") || "";
      if (auth !== `Bearer ${env.ADMIN_TOKEN}`) {
        return jsonResponse({ error: "Unauthorized" }, 401);
      }
      const targetName = url.searchParams.get("name");
      const targetScore = url.searchParams.get("score");
      let nextBoard = [];
      if (targetName || targetScore) {
        const board = await readBoard(env);
        const cleanTarget = targetName ? sanitizeName(targetName) : null;
        const numScore = targetScore !== null ? Math.floor(Number(targetScore)) : null;
        nextBoard = board.filter((e) => {
          if (cleanTarget && e.name !== cleanTarget) return true;
          if (numScore !== null && e.score !== numScore) return true;
          return false;
        });
      }
      await env.LEADERBOARD_KV.put(KV_KEY, JSON.stringify(nextBoard));
      return jsonResponse({ ok: true, entries: nextBoard.slice(0, 10), is_global: true });
    }

    return jsonResponse({ error: "Method not allowed" }, 405);
  },
};
