class ApiConstants {
  // static const String baseUrl = "http://localhost:3000";
  static const String baseUrl = "http://134.209.219.209"; // USB via adb reverse tcp:3000 tcp:3000
  // static const String baseUrl =
      // "http://192.168.1.8:3000"; // physical device on same WiFi

  static String fixStorageUrl(String? url) {
    if (url == null || url.isEmpty) return url ?? '';
    final host = Uri.parse(baseUrl).host;
    return url.replaceFirst('http://localhost', 'http://$host');
  }

  static String imageCacheKey(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    return uri.replace(query: '').toString();
  }
}
