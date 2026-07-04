class ApiConstants {
  // 10.0.2.2 is the Android emulator alias for the host machine's localhost
  // static const String baseUrl = "http://localhost:3000";
  static const String baseUrl = "http://134.209.219.209"; // USB via adb reverse tcp:3000 tcp:3000
  // static const String baseUrl =
      // "http://192.168.1.8:3000"; // physical device on same WiFi
  // static const String baseUrl = "http://10.0.2.2:3000";    // Android emulator

  // MinIO presigned URLs use "localhost" which devices can't reach.
  // Replace it with the same host IP used for the API server.
  static String fixStorageUrl(String? url) {
    if (url == null || url.isEmpty) return url ?? '';
    final host = Uri.parse(baseUrl).host;
    return url.replaceFirst('http://localhost', 'http://$host');
  }

  /// MinIO presigned URLs carry a rotating signature query string (they
  /// expire hourly), so the same underlying photo gets a different URL every
  /// time it's re-fetched. Caching image widgets by the full URL would treat
  /// every refresh as a brand-new image and re-download it. This strips the
  /// query string so the cache key is just the stable object path.
  static String imageCacheKey(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    return uri.replace(query: '').toString();
  }
}
