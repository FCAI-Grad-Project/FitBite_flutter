import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../../Log/models/food_item.dart';
import '../models/scan_result.dart';

class ScanService {
  static const _base = ApiConstants.baseUrl;

  // ── Detection API ─────────────────────────────────────────────────────────

  /// Upload [photo] and return the detection ID (status will be "pending").
  Future<String> submitDetection(File photo) async {
    final token = await ApiClient.getAccessToken();
    final uri = Uri.parse('$_base/api/detection');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await http.MultipartFile.fromPath(
        'file',
        photo.path,
        contentType: _mediaTypeOf(photo.path),
      ));

    final streamed =
        await request.send().timeout(const Duration(seconds: 30));
    final body = await streamed.stream.bytesToString();
    final json = jsonDecode(body) as Map<String, dynamic>;

    if (streamed.statusCode != 202 && streamed.statusCode != 200) {
      throw Exception(json['message'] ?? 'Submission failed (${streamed.statusCode})');
    }
    return json['data']['id'] as String;
  }

  /// Fetch the current state of a detection by [id].
  /// Returns the raw `data` object: { status, ml_response, error_msg, … }.
  Future<Map<String, dynamic>> getDetection(String id) async {
    final token = await ApiClient.getAccessToken();
    final response = await http.get(
      Uri.parse('$_base/api/detection/$id'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Fetch failed (${response.statusCode})');
    }
    return jsonDecode(response.body)['data'] as Map<String, dynamic>;
  }

  /// Paginated detection history.
  Future<List<DetectionRecord>> getHistory({int page = 1, int limit = 10}) async {
    final token = await ApiClient.getAccessToken();
    final response = await http.get(
      Uri.parse('$_base/api/detection?page=$page&limit=$limit'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('History fetch failed (${response.statusCode})');
    }
    final data = jsonDecode(response.body)['data'] as Map<String, dynamic>;
    return (data['detections'] as List)
        .map((e) => DetectionRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ── Barcode ────────────────────────────────────────────────────────────────

  /// Look up an ingredient by [code]. Returns `null` if no product matches.
  Future<FoodItem?> lookupBarcode(String code) async {
    final response = await http
        .get(Uri.parse('$_base/api/ingredients/barcode/$code'))
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 404) return null;
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(json['message'] ?? 'Lookup failed (${response.statusCode})');
    }
    return FoodItem.fromJson(json['data'] as Map<String, dynamic>);
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  static MediaType _mediaTypeOf(String path) {
    final ext = path.split('.').last.toLowerCase();
    switch (ext) {
      case 'png':
        return MediaType('image', 'png');
      case 'webp':
        return MediaType('image', 'webp');
      case 'heic':
      case 'heif':
        return MediaType('image', 'heic');
      case 'gif':
        return MediaType('image', 'gif');
      default:
        return MediaType('image', 'jpeg');
    }
  }
}
