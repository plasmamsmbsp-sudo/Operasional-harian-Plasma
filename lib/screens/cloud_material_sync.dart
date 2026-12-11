import 'dart:convert';
import 'package:http/http.dart' as http;

class CloudMaterialSync {
  static const String endpointUrl =
      'https://gpqjnftmvbhmbjjbwroa.supabase.co/rest/v1/material_work_sync';
    static Map<String, String> _buildHeaders(String apiKey) {
    final key = apiKey.trim();
    return {
      'Content-Type': 'application/json',
      'Prefer': 'return=representation',
      if (key.isNotEmpty) 'apikey': key,
      if (key.isNotEmpty) 'Authorization': 'Bearer $key',
    };
    }
    static Map<String, dynamic> _toPayloadMap(dynamic item) {
    if (item is Map<String, dynamic>) {
      return Map<String, dynamic>.from(item);
    }
    if (item is Map) {
      return Map<String, dynamic>.from(item);
    }
    try {
      final dynamic rawJson = (item as dynamic).toJson();
      if (rawJson is Map) {
        return Map<String, dynamic>.from(rawJson);
      }
      return {'data': rawJson};
    } catch (_) {
      return {'raw': item.toString()};
    }
    }
    static Future<void> pushData({
    required List<dynamic> records,
    required String apiKey,
    String url = endpointUrl,
  }) async {
    if (records.isEmpty) return;

    final rows = records.map((item) => {'payload': _toPayloadMap(item)}).toList();

    final response = await http.post(
      Uri.parse(url.trim()),
      headers: _buildHeaders(apiKey),
      body: jsonEncode(rows),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Upload cloud gagal (${response.statusCode}): ${response.body}',
      );
    }
    }
    static Future<List>> pullData({
    required String apiKey,
    String url = endpointUrl,
  }) async {
    final response = await http.get(
      Uri.parse(url.trim()),
      headers: _buildHeaders(apiKey),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Ambil data cloud gagal (${response.statusCode}): ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) return [];

    return decoded.whereType().map((row) {
      final mapRow = Map<String, dynamic>.from(row);
      final payload = mapRow['payload'];
      if (payload is Map) {
        return Map<String, dynamic>.from(payload);
      }
      return mapRow;
    }).toList();
    }
    static Future<List>> syncBidirectional({
    required List<dynamic> localRecords,
    required String apiKey,
    String url = endpointUrl,
  }) async {
    await pushData(records: localRecords, apiKey: apiKey, url: url);
    return pullData(apiKey: apiKey, url: url);
  }
}
