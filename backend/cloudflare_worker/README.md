# Shared Global Leaderboard Backend (Cloudflare Worker + KV)

Static GitHub Pages hosting cannot store shared state across different visitors, so this lightweight Cloudflare Worker provides a free-tier, CORS-enabled REST endpoint for **Sabre Wulf Reimagined**.

## Deploy Steps
1. Install Wrangler and authenticate:
   ```bash
   npm install -g wrangler
   wrangler login
   ```
2. Create the KV namespace and copy the returned `id` into `wrangler.toml`:
   ```bash
   wrangler kv namespace create LEADERBOARD_KV
   ```
3. Deploy the Worker:
   ```bash
   wrangler deploy
   ```
4. Set the deployed URL (e.g. `https://sabrewulf-leaderboard.<your-subdomain>.workers.dev/leaderboard`) in `core/net/sw_leaderboard_client.gd` (`DEFAULT_ENDPOINT_URL`) or at runtime in Settings / `SABREWULF_LEADERBOARD_URL`.
5. (Optional) Set an admin secret for `DELETE /leaderboard` moderation without committing any key:
   ```bash
   wrangler secret put ADMIN_TOKEN
   ```
