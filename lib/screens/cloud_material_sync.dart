import 'dart:convert';
import 'dart:io';

class CloudMaterialSync {
  static const String defaultEndpointUrl =
      'https://gpqjnftmvbhmbjjbwroa.supabase.co/rest/v1/material_work_sync';

  static String get endpointUrl => defaultEndpointUrl;

  static Map<String, dynamic> normalizeMap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      return raw.map((k, v) => MapEntry(k.toString(), normalizeValue(v)));
    }
    if (raw is Map) {
      final out = <String, dynamic>{};
      raw.forEach((k, v) {
        out[k.toString()] = normalizeValue(v);
      });
      return out;
    }
    return <String, dynamic>{};
  }

  static dynamic normalizeValue(dynamic val) {
    if (val is Map) {
      return normalizeMap(val);
    }
    if (val is List) {
      return val.map(normalizeValue).toList();
    }
    return val;
  }

  static List<Map<String, dynamic>> normalizeMapList(dynamic raw) {
    if (raw == null) return <Map<String, dynamic>>[];

    dynamic decoded = raw;
    if (decoded is String && decoded.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(decoded);
      } catch (_) {
        return <Map<String, dynamic>>[];
      }
    }

    if (decoded is! List) return <Map<String, dynamic>>[];

    final out = <Map<String, dynamic>>[];
    for (final item in decoded) {
      if (item == null) continue;
      if (item is Map) {
        out.add(normalizeMap(item));
      } else if (item is String && item.trim().isNotEmpty) {
        try {
          final parsed = jsonDecode(item);
          if (parsed is Map) {
            out.add(normalizeMap(parsed));
          }
        } catch (_) {}
      }
    }
    return out;
  }

  static Uri _buildUri(String? url, String apiKey, {Map? extraParams}) {
    final raw = (url ?? '').trim().isNotEmpty ? url!.trim() : defaultEndpointUrl;
    final base = Uri.parse(raw);
    final params = <String, String>{};
    base.queryParameters.forEach((k, v) {
      params[k.toString()] = v.toString();
    });
    if (extraParams != null) {
      extraParams.forEach((k, v) {
        if (k != null && v != null) {
          params[k.toString()] = v.toString();
        }
      });
    }
    final cleanKey = apiKey.trim();
    if (cleanKey.isNotEmpty) {
      params['apikey'] = cleanKey;
    }
    return base.replace(queryParameters: params);
  }

  static void _applyAuthHeaders(
    HttpClientRequest req,
    String apiKey, {
    bool upsert = false,
  }) {
    final cleanKey = apiKey.trim();
    req.headers.set('Content-Type', 'application/json');
    req.headers.set('Accept', 'application/json');
    if (cleanKey.isNotEmpty) {
      req.headers.set('apikey', cleanKey);
      req.headers.set('Authorization', 'Bearer $cleanKey');
    }
    if (upsert) {
      req.headers.set(
        'Prefer',
        'resolution=merge-duplicates,return=representation',
      );
    }
  }

  static Future<List<Map<String, dynamic>>> pullData({
    required String apiKey,
    String? url,
    Map? queryParams,
  }) async {
    final client = HttpClient();
    try {
      final uri = _buildUri(url, apiKey, extraParams: queryParams);
      final req = await client.getUrl(uri);
      _applyAuthHeaders(req, apiKey, upsert: false);
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();

      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException(
          'Pull gagal (HTTP ${res.statusCode}): $body',
          uri: uri,
        );
      }
      if (body.trim().isEmpty) {
        return <Map<String, dynamic>>[];
      }

      final decoded = jsonDecode(body);
      if (decoded is! List) {
        return <Map<String, dynamic>>[];
      }

      final results = <Map<String, dynamic>>[];
      for (final row in decoded) {
        if (row is! Map) continue;
        final mapRow = normalizeMap(row);
        final payload = mapRow['payload'];

        if (payload is Map) {
          results.add(normalizeMap(payload));
        } else if (payload is String && payload.trim().isNotEmpty) {
          try {
            final inner = jsonDecode(payload);
            if (inner is Map) {
              results.add(normalizeMap(inner));
            }
          } catch (_) {}
        } else {
          results.add(mapRow);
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
      final uri = _buildUri(url, apiKey, extraParams: {'on_conflict': 'id'});
      final rows = <Map<String, dynamic>>[];

      for (final item in records) {
        Map<String, dynamic>? pMap;
        if (item is Map) {
          pMap = normalizeMap(item);
        } else {
          try {
            final dynamic dyn = item;
            final rawJson = dyn.toJson();
            if (rawJson is Map) {
              pMap = normalizeMap(rawJson);
            }
          } catch (_) {}
        }

        if (pMap != null && pMap.isNotEmpty) {
          rows.add({
            'id': (pMap['id'] ?? '').toString(),
            'payload': pMap,
          });
        }
      }

      if (rows.isEmpty) {
        return;
      }

      final req = await client.postUrl(uri);
      _applyAuthHeaders(req, apiKey, upsert: true);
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

  static Future<List<Map<String, dynamic>>> syncBidirectional({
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
    final pulled = await pullData(
      apiKey: apiKey,
      url: url,
      queryParams: queryParams,
    );
    return normalizeMapList(pulled);
  }

  static Future<void> deleteRecord({
    required String id,
    required String apiKey,
    String? url,
  }) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return;

    final client = HttpClient();
    try {
      final uri = _buildUri(url, apiKey, extraParams: {'id': 'eq.$cleanId'});
      final req = await client.deleteUrl(uri);
      _applyAuthHeaders(req, apiKey, upsert: false);
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException(
          'Delete gagal (HTTP ${res.statusCode}): $body',
          uri: uri,
        );
      }
    } finally {
      client.close(force: true);
    }
  }
}
