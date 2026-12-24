class ApiConstants {
  // Cloudflare Worker Production URL
  static const String workerBaseUrl =
      'https://kesaro-ai-application-android.narotechindia.workers.dev';

  // Request Headers
  static const Map<String, String> headers = {
    'Content-Type': 'application/json',
    'Accept': 'text/event-stream, application/json',
  };
}
