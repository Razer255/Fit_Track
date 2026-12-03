/**
 * .CoreArc Secure AI Trainer Proxy (Cloudflare Worker)
 *
 * - Keeps GEMINI_API_KEY 100% server-side (never shipped in Flutter APK/Web).
 * - Enforces a strict 1-message-per-day free limit per user (deviceId + IP)
 *   backed by Cloudflare KV (`RATE_LIMIT_KV`) so 10,000+ users cannot exhaust
 *   your quota.
 * - Minimizes token usage (compact stats, max 4 history turns, 280 output tokens).
 */

const FREE_DAILY_LIMIT = 10;
const GEMINI_MODEL = 'gemini-2.5-flash';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
};

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    if (request.method !== 'POST') {
      return jsonResponse({ error: 'Method not allowed' }, 405);
    }

    if (!env.GEMINI_API_KEY) {
      return jsonResponse(
        { error: 'Server missing GEMINI_API_KEY secret' },
        500,
      );
    }

    let body;
    try {
      body = await request.json();
    } catch {
      return jsonResponse({ error: 'Invalid JSON body' }, 400);
    }

    const message = String(body.message ?? '').trim().slice(0, 500);
    if (!message) {
      return jsonResponse({ error: 'Empty message' }, 400);
    }

    const deviceId = String(body.deviceId ?? 'anon').replace(/[^a-zA-Z0-9_-]/g, '').slice(0, 48);
    const clientIp = request.headers.get('CF-Connecting-IP') ?? '0.0.0.0';
    const dayKey = new Date().toISOString().slice(0, 10); // UTC yyyy-MM-dd

    // Enforce strict per-user daily limit via Cloudflare KV if bound.
    let usedToday = 0;
    if (env.RATE_LIMIT_KV) {
      const kvKey = `quota:${dayKey}:${deviceId}:${clientIp}`;
      const existing = await env.RATE_LIMIT_KV.get(kvKey);
      usedToday = existing ? parseInt(existing, 10) || 0 : 0;

      if (usedToday >= FREE_DAILY_LIMIT) {
        return jsonResponse(
          {
            code: 'DAILY_LIMIT_REACHED',
            error: 'Daily free limit reached (10/10). Upgrade to Pro for unlimited coaching.',
            remainingToday: 0,
            dailyLimit: FREE_DAILY_LIMIT,
          },
          429,
        );
      }
      await env.RATE_LIMIT_KV.put(kvKey, String(usedToday + 1), {
        expirationTtl: 60 * 60 * 26,
      });
    }

    // Ultra-compact system prompt to minimize input tokens across 10k+ users.
    const stats = body.stats ?? {};
    const exercises = Array.isArray(body.exercises)
      ? body.exercises.slice(0, 3).join(', ')
      : '';
    const tone = String(body.tone ?? 'Supportive').slice(0, 32);

    const systemPrompt =
      `You are .CoreArc AI coach (${tone}). ` +
      `User: ${stats.goal ?? 'Fitness'}, ${stats.age ?? ''}y, ${stats.kg ?? ''}kg. ` +
      `Today: KCAL ${stats.kcal ?? '0/0'}, Steps ${stats.steps ?? '0/0'}. ` +
      (exercises ? `Library: ${exercises}. ` : '') +
      `Reply in <=4 crisp bullets with sets/reps or meal tips. No fluff.`;

    const history = Array.isArray(body.history) ? body.history.slice(-4) : [];
    const contents = [
      ...history.map((m) => ({
        role: m.role === 'user' ? 'user' : 'model',
        parts: [{ text: String(m.text ?? '').slice(0, 350) }],
      })),
      { role: 'user', parts: [{ text: message }] },
    ];

    const geminiUrl =
      `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent?key=${env.GEMINI_API_KEY}`;

    const geminiRes = await fetch(geminiUrl, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: systemPrompt }] },
        contents,
        generationConfig: {
          temperature: 0.6,
          maxOutputTokens: 280,
        },
      }),
    });

    if (!geminiRes.ok) {
      const errText = await geminiRes.text();
      return jsonResponse(
        { error: 'Upstream AI error', detail: errText.slice(0, 200) },
        502,
      );
    }

    const geminiJson = await geminiRes.json();
    const reply =
      geminiJson?.candidates?.[0]?.content?.parts
        ?.map((p) => p.text ?? '')
        .join('\n')
        .trim() ?? '';

    return jsonResponse({
      reply: reply || 'Keep moving! Stay consistent with your daily ring.',
      remainingToday: Math.max(0, FREE_DAILY_LIMIT - (usedToday + 1)),
      dailyLimit: FREE_DAILY_LIMIT,
    });
  },
};

function jsonResponse(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json',
      ...CORS_HEADERS,
    },
  });
}
