/// Response-shape tolerance layer.
///
/// Backend v1.0 returns plain JSON bodies and errors shaped `{"error": "..."}`,
/// while the proposed contract wraps payloads in `{status, data}` envelopes.
/// Repositories use these helpers so both shapes parse without UI changes —
/// the contract swap stays inside this file.
class ApiEnvelope {
  ApiEnvelope._();

  /// Extracts a payload map from either `{status:.., data:{...}}` or a plain
  /// JSON object body.
  static Map<String, dynamic> dataMap(Object? body) {
    if (body is Map) {
      final map = Map<String, dynamic>.from(body);
      final data = map['data'];
      if (data is Map) return Map<String, dynamic>.from(data);
      return map;
    }
    return const {};
  }

  /// Extracts a list payload from a plain list body, a `data: []` envelope, or
  /// a `data: {items: []}` envelope. [listKeys] lets callers nominate extra
  /// container keys (checked in order inside `data`).
  static List<dynamic> dataList(Object? body,
      {List<String> listKeys = const ['items']}) {
    if (body is List) return body;
    if (body is! Map) return const [];
    final map = Map<String, dynamic>.from(body);
    final data = map['data'];
    if (data is List) return data;
    if (data is Map) {
      final inner = Map<String, dynamic>.from(data);
      for (final key in listKeys) {
        final value = inner[key];
        if (value is List) return value;
      }
      return const [];
    }
    for (final key in listKeys) {
      final value = map[key];
      if (value is List) return value;
    }
    return const [];
  }

  /// Human-readable error text from `{"error": ...}` (v1.0) or similar shapes.
  static String? errorMessage(Object? body) {
    if (body is! Map) return null;
    final map = Map<String, dynamic>.from(body);
    final candidates = [
      map['error'],
      map['message'],
      if (map['data'] is Map)
        Map<String, dynamic>.from(map['data'] as Map)['error'],
    ];
    for (final candidate in candidates) {
      if (candidate != null && candidate.toString().trim().isNotEmpty) {
        return candidate.toString();
      }
    }
    return null;
  }
}
