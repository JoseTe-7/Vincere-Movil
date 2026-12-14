import 'dart:convert';

/// JSON with the keys of every object sorted, so equal values give equal text.
String canonicalJson(Object? value) => jsonEncode(_sorted(value));

Object? _sorted(Object? v) => switch (v) {
      Map() => {for (final k in v.keys.map((k) => '$k').toList()..sort()) k: _sorted(v[k])},
      List() => [for (final e in v) _sorted(e)],
      _ => v,
    };

bool jsonEquals(Object? a, Object? b) => canonicalJson(a) == canonicalJson(b);
