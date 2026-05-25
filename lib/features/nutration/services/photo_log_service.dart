import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';

class PhotoLogService {
  final String _base = ApiConstants.baseUrl;

  bool _ok(int code) => code >= 200 && code < 300;

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<bool> uploadPhoto(DateTime date, File photo) async {
    try {
      final token = await ApiClient.getAccessToken();
      final uri = Uri.parse('$_base/api/logs/${_fmt(date)}/photo');
      final req = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(await http.MultipartFile.fromPath('image', photo.path));
      final streamed = await req.send();
      debugPrint('uploadPhoto ${streamed.statusCode}');
      return _ok(streamed.statusCode);
    } catch (e) {
      debugPrint('PhotoLogService.uploadPhoto: $e');
      return false;
    }
  }

  Future<bool> deletePhoto(DateTime date, String entryId) async {
    try {
      final r = await ApiClient.delete(
        Uri.parse('$_base/api/logs/${_fmt(date)}/photo/$entryId'),
      );
      return _ok(r.statusCode);
    } catch (e) {
      debugPrint('PhotoLogService.deletePhoto: $e');
      return false;
    }
  }
}
