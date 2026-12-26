/// Masks credentials before request and response details reach debug logs.
library;

const _sensitiveKeys = {
  'authorization',
  'access_token',
  'refresh_token',
  'otp',
  'pin',
  'password',
};

const _mask = '***';

/// Returns a copy of [value] with credential fields replaced by `***`.
Object? redactForLog(Object? value) {
  if (value is Map) {
    return value.map(
      (key, inner) => MapEntry(
        key,
        _sensitiveKeys.contains(key.toString().toLowerCase())
            ? _mask
            : redactForLog(inner),
      ),
    );
  }
  if (value is List) {
    return value.map(redactForLog).toList();
  }
  return value;
}
