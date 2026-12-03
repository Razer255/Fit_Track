# .CoreArc Secure AI Proxy (Cloudflare Workers)

This Worker keeps your `GEMINI_API_KEY` completely off the mobile/web app, enforces a **10 messages/day** free limit per user, and minimizes token usage.

## Deploy in 3 Commands (Free Tier)

```bash
cd backend/cloudflare-worker
npx wrangler login
npx wrangler kv namespace create RATE_LIMIT_KV
# Paste the returned id into wrangler.toml under [[kv_namespaces]]
npx wrangler secret put GEMINI_API_KEY
npx wrangler deploy
```

Then run/build Flutter pointing at your deployed Worker URL:

```bash
flutter run --dart-define=AI_PROXY_URL=https://corearc-ai-proxy.<your-subdomain>.workers.dev
```

## Local Testing (Before Deploying)

Paste your key into `backend/cloudflare-worker/.dev.vars` (gitignored):

```env
GEMINI_API_KEY=your_key_here
```

And run `npx wrangler dev` (serves at `http://127.0.0.1:8787`), or pass `--dart-define=GEMINI_API_KEY=your_key_here` when running Flutter locally.
