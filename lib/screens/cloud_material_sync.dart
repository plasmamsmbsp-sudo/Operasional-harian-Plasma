import 'dart:convert';
import 'dart:io';

class CloudMaterialSync {
  static const String defaultEndpointUrl =
      'https://gpqjnftmvbhmbjjbwroa.supabase.co/rest/v1/material_work_sync';

  static String get endpointUrl => defaultEndpointUrl;

  static Map _buildHeaders({
    required String apiKey,
    bool preferUpsert = false,
  }) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (apiKey.trim().isNotEmpty && apiKey != 'ISI_ANON_KEY_SUPABASE_ANDA') {
      headers['apikey'] = apiKey.trim();
      headers['Authorization'] = 'Bearer ' + apiKey.trim();
    }
    if (preferUpsert) {
      headers['Prefer'] = 'resolution=merge-duplicates,return=representation';
    }
    return headers;
  }

  static Uri _resolveUri(String? url, {Map? queryParams}) {
    final raw = (url ?? '').trim().isNotEmpty ? url!.trim() : defaultEndpointUrl;
    final base = Uri.parse(raw);
    if (queryParams == null || queryParams.isEmpty) return base;
    final merged = <String, String>{};
    base.queryParameters.forEach((k, v) {
      merged[k.toString()] = v.toString();
    });
    queryParams.forEach((k, v) {
      if (k != null && v != null) {
        merged[k.toString()] = v.toString();
      }
    });
    return base.replace(queryParameters: merged);
  }

  static Future<List>> pullData({
    required String apiKey,
    String? url,
    Map? queryParams,
  }) async {
    final client = HttpClient();
    try {
      final uri = _resolveUri(url, queryParams: queryParams);
      final req = await client.getUrl(uri);
      _buildHeaders(apiKey: apiKey).forEach((k, v) {
        req.headers.set(k.toString(), v.toString());
      });
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();

      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException(
          'Pull gagal (HTTP ${res.statusCode}): $body',
          uri: uri,
        );
      }
      if (body.trim().isEmpty) {
        return [];
      }

      final decoded = jsonDecode(body);
      if (decoded is! List) {
        return [];
      }

      final results = >[];
      for (final row in decoded) {
        if (row is Map) {
          final mapRow = <String, dynamic>{};
          row.forEach((k, v) {
            mapRow[k.toString()] = v;
          });
          if (mapRow['payload'] is Map) {
            final pMap = <String, dynamic>{};
            (mapRow['payload'] as Map).forEach((k, v) {
              pMap[k.toString()] = v;
            });
            results.add(pMap);
          } else if (mapRow['payload'] is String &&
              (mapRow['payload'] as String).trim().isNotEmpty) {
            final inner = jsonDecode(mapRow['payload'] as String);
            if (inner is Map) {
              final pMap = <String, dynamic>{};
              inner.forEach((k, v) {
                pMap[k.toString()] = v;
              });
              results.add(pMap);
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
    required List records,
    required String apiKey,
    String? url,
  }) async {
    if (records.isEmpty) {
      return;
    }

    final client = HttpClient();
    try {
      final uri = _resolveUri(url, queryParams: {'on_conflict': 'id'});
      final rows = [];

      for (final item in records) {
        if (item is Map) {
          final m = <String, dynamic>{};
          item.forEach((k, v) {
            m[k.toString()] = v;
          });
          rows.add({
            'id': (m['id'] ?? '').toString(),
            'payload': m,
          });
        } else {
          try {
            final dynamic dyn = item;
            final rawJson = dyn.toJson();
            if (rawJson is Map) {
              final pMap = <String, dynamic>{};
              rawJson.forEach((k, v) {
                pMap[k.toString()] = v;
              });
              rows.add({
                'id': (pMap['id'] ?? '').toString(),
                'payload': pMap,
              });
            }
          } catch (_) {}
        }
      }

      if (rows.isEmpty) {
        return;
      }

      final req = await client.postUrl(uri);
      _buildHeaders(apiKey: apiKey, preferUpsert: true).forEach((k, v) {
        req.headers.set(k.toString(), v.toString());
      });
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
    required List localRecords,
    required String apiKey,
    String? url,
    Map? queryParams,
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
