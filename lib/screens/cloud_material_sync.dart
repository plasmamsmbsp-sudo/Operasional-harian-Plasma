import 'dart:convert';
import 'dart:io';

class CloudMaterialSync {
  static const String defaultEndpointUrl =
      'https://gpqjnftmvbhmbjjbwroa.supabase.co/rest/v1/material_work_sync';

  static String get endpointUrl => defaultEndpointUrl;

  static Map<String, String> _buildHeaders({
    required String apiKey,
    bool preferUpsert = false,
  }) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (apiKey.trim().isNotEmpty && apiKey != 'ISI_ANON_KEY_SUPABASE_ANDA') {
      headers['apikey'] = apiKey.trim();
      headers['Authorization'] = 'Bearer ${apiKey.trim()}';
    }
    if (preferUpsert) {
      headers['Prefer'] = 'resolution=merge-duplicates,return=representation';
    }
    return headers;
  }

  static Uri _resolveUri(String? url, {Map<String, String>? queryParams}) {
    final raw = (url ?? '').trim().isNotEmpty ? url!.trim() : defaultEndpointUrl;
    final base = Uri.parse(raw);
    if (queryParams == null || queryParams.isEmpty) return base;
    final merged = <String, String>{...base.queryParameters, ...queryParams};
    return base.replace(queryParameters: merged);
  }

  static Future<List>> pullData({
    required String apiKey,
    String? url,
    Map<String, String>? queryParams,
  }) async {
    final client = HttpClient();
    try {
      final uri = _resolveUri(url, queryParams: queryParams);
      final req = await client.getUrl(uri);
      _buildHeaders(apiKey: apiKey).forEach(req.headers.set);
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();

      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException(
          'Pull gagal (HTTP ${res.statusCode}): $body',
          uri: uri,
        );
      }
      if (body.trim().isEmpty) {
        return >[];
      }

      final decoded = jsonDecode(body);
      if (decoded is! List) {
        return >[];
      }

      final results = >[];
      for (final row in decoded) {
        if (row is Map) {
          final mapRow = Map<String, dynamic>.from(row);
          if (mapRow['payload'] is Map) {
            results.add(Map<String, dynamic>.from(mapRow['payload'] as Map));
          } else if (mapRow['payload'] is String &&
              (mapRow['payload'] as String).trim().isNotEmpty) {
            final inner = jsonDecode(mapRow['payload'] as String);
            if (inner is Map) {
              results.add(Map<String, dynamic>.from(inner));
            }
          } else {
            results.add(mapRow);
          }
        }
      }
      return results;
    } finally {
      client.close(force: true);
    }
  }

  static Future<void> pushData({
    required List<dynamic> records,
    required String apiKey,
    String? url,
  }) async {
    if (records.isEmpty) {
      return;
    }

    final client = HttpClient();
    try {
      final uri = _resolveUri(url, queryParams: {'on_conflict': 'id'});
      final rows = >[];

      for (final item in records) {
        if (item is Map) {
          final m = Map<String, dynamic>.from(item);
          rows.add({
            'id': (m['id'] ?? '').toString(),
            'payload': m,
          });
        } else {
          try {
            final dynamic dyn = item;
            final Map<String, dynamic> payloadMap =
                Map<String, dynamic>.from(dyn.toJson() as Map);
            rows.add({
              'id': (payloadMap['id'] ?? '').toString(),
              'payload': payloadMap,
            });
          } catch (_) {}
        }
      }

      if (rows.isEmpty) {
        return;
      }

      final req = await client.postUrl(uri);
      _buildHeaders(apiKey: apiKey, preferUpsert: true)
          .forEach(req.headers.set);
      req.write(jsonEncode(rows));

      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException(
          'Push gagal (HTTP ${res.statusCode}): $body',
          uri: uri,
        );
      }
    } finally {
      client.close(force: true);
    }
  }

  static Future<List>> syncBidirectional({
    required List<dynamic> localRecords,
    required String apiKey,
    String? url,
    Map<String, String>? queryParams,
  }) async {
    if (localRecords.isNotEmpty) {
      await pushData(
        records: localRecords,
        apiKey: apiKey,
        url: url,
      );
    }
    return pullData(
      apiKey: apiKey,
      url: url,
      queryParams: queryParams,
    );
  }
}
