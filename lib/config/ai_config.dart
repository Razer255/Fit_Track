/// Compile-time AI endpoint configuration.
///
/// For production, set `AI_PROXY_URL` to your Cloudflare Worker URL so no
/// API key is ever shipped inside the app binary:
///   flutter build apk --dart-define=AI_PROXY_URL=https://your-worker.workers.dev
///
/// For local developer testing only, you may pass `GEMINI_API_KEY`:
///   flutter run --dart-define=GEMINI_API_KEY=your_key_here
class AiConfig {
  AiConfig._();

  static const String proxyUrl = String.fromEnvironment('AI_PROXY_URL');
  static const String devGeminiApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const int freeDailyMessageLimit = 10;
}
