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
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (apiKey.trim().isNotEmpty && apiKey != 'sb_publishable_JYCCxTQIYubHth9zKMKB3w_JpxIvwwD') {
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
    final merged = {};
    base.queryParameters.forEach((k, v) {
      merged[k.toString()] = v.toString();
    });
    queryParams.forEach((k, v) {
      if (k != null && v != null) {
        merged[k.toString()] = v.toString();
      }
    });
    return base.replace(queryParameters: merged.cast());
  }

  static Future pullData({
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

      final results = [];
      for (final row in decoded) {
        if (row is Map) {
          final mapRow = {};
          row.forEach((k, v) {
            mapRow[k.toString()] = v;
          });
          if (mapRow['payload'] is Map) {
            final pMap = {};
            (mapRow['payload'] as Map).forEach((k, v) {
              pMap[k.toString()] = v;
            });
            results.add(pMap);
          } else if (mapRow['payload'] is String &&
              (mapRow['payload'] as String).trim().isNotEmpty) {
            final inner = jsonDecode(mapRow['payload'] as String);
            if (inner is Map) {
              final pMap = {};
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

  static Future pushData({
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
          final m = {};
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
              final pMap = {};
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

  static Future syncBidirectional({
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
    if (pulled is List) {
      final out = [];
      for (final item in pulled) {
        if (item is Map) {
          final m = {};
          item.forEach((k, v) {
            m[k.toString()] = v;
          });
          out.add(m);
        }
      }
      return out;
    }
    return [];
  }
}
