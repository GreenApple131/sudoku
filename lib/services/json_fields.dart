/// Strict readers for decoded JSON. Every mismatch throws a
/// [FormatException], so callers handle bad data in one place.
library;

Map<String, Object?> asJsonObject(Object? value) {
  if (value is Map<String, Object?>) return value;
  throw FormatException('Expected an object, found ${value.runtimeType}');
}

List<Object?> asJsonList(Object? value) {
  if (value is List<Object?>) return value;
  throw FormatException('Expected a list, found ${value.runtimeType}');
}

int asJsonInt(Object? value, {int? min, int? max}) {
  if (value is! int) {
    throw FormatException('Expected an integer, found ${value.runtimeType}');
  }
  if ((min != null && value < min) || (max != null && value > max)) {
    throw FormatException('$value is outside [$min, $max]');
  }
  return value;
}

extension JsonFields on Map<String, Object?> {
  int intField(String key, {int? min, int? max}) =>
      asJsonInt(this[key], min: min, max: max);

  String stringField(String key) {
    final value = this[key];
    if (value is String) return value;
    throw FormatException('"$key" should be a string');
  }

  bool boolField(String key) {
    final value = this[key];
    if (value is bool) return value;
    throw FormatException('"$key" should be a boolean');
  }

  List<Object?> listField(String key) => asJsonList(this[key]);

  /// The enum value of [values] whose name is stored under [key].
  T enumField<T extends Enum>(String key, List<T> values) {
    final name = stringField(key);
    for (final value in values) {
      if (value.name == name) return value;
    }
    throw FormatException('Unknown value "$name" for "$key"');
  }
}
