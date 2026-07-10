/// Defensive coercion helpers for loosely-typed JSON / API payloads.
///
/// Using `as Map<String, dynamic>? ?? {}` only guards against `null` — if the
/// server sends a value of the wrong shape (e.g. a `List` where a `Map` is
/// expected) the cast still throws. These helpers return an empty container
/// instead of throwing.
class JsonUtils {
  JsonUtils._();

  /// Returns [value] as a `Map<String, dynamic>`, or an empty map if it isn't
  /// a map.
  static Map<String, dynamic> asMap(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  /// Returns [value] as a `List<dynamic>`, or an empty list if it isn't a list.
  static List<dynamic> asList(dynamic value) =>
      value is List ? List<dynamic>.from(value) : const <dynamic>[];

  /// Returns [value] as a `List<Map<String, dynamic>>`, dropping non-map
  /// entries; an empty list if [value] isn't a list.
  static List<Map<String, dynamic>> asMapList(dynamic value) => value is List
      ? value
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false)
      : const <Map<String, dynamic>>[];
}
