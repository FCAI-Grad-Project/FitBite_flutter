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
}
