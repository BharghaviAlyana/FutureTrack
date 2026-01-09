// Utilities to safely convert dynamic values returned by Firebase Realtime Database
// (which often come back as LinkedHashMap<dynamic,dynamic>) into
// strongly-typed Dart maps/lists (Map<String, dynamic>, List<dynamic>).

Map<String, dynamic> mapFromSnapshot(dynamic value) {
  if (value == null) return <String, dynamic>{};
  if (value is Map) {
    final out = <String, dynamic>{};
    value.forEach((k, v) {
      final key = k?.toString() ?? '';
      out[key] = _convertValue(v);
    });
    return out;
  }
  return <String, dynamic>{};
}

dynamic _convertValue(dynamic v) {
  if (v == null) return null;
  if (v is Map) return mapFromSnapshot(v);
  if (v is List) return v.map((e) => _convertValue(e)).toList();
  return v;
}
