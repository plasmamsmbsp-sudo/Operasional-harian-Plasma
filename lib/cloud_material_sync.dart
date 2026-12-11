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

  /// Mengirim daftar data (List atau List<Object yang punya toJson()>)
  /// ke kolom `payload` (jsonb) di tabel `material_work_sync`.
  static Future<void> pushData({
    required List<dynamic> records,
    required String apiKey,
    String url = endpointUrl,
  }) async {
    if (records.isEmpty) return;

    final rows = records.map((item) {
      if (item is Map<String, dynamic>) {
        return {'payload': item};
      }
      if (item is Map) {
        return {'payload': Map<String, dynamic>.from(item)};
      }
      try {
        final dynamic jsonObj = (item as dynamic).toJson();
        return {'payload': jsonObj};
      } catch (_) {
        return {
          'payload': {'raw': item.toString()}
        };
      }
    }).toList();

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

  /// Mengambil seluruh baris dari `material_work_sync` dan mengembalikan
  /// isi objek di dalam kolom `payload`.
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

  /// Sinkronisasi dua arah sekaligus: kirim data lokal lalu tarik data cloud.
  static Future<List>> syncBidirectional({
    required List<dynamic> localRecords,
    required String apiKey,
    String url = endpointUrl,
  }) async {
    await pushData(records: localRecords, apiKey: apiKey, url: url);
    return pullData(apiKey: apiKey, url: url);
  }
}
