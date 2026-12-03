/// Minimal, zero-dependency, deterministic JSON Logic evaluator for CivicDesk.
library;

abstract final class JsonLogic {
  /// Evaluates a JSON Logic [rule] expression against [data].
  static Object? apply(Object? rule, Map<String, Object?> data) {
    if (rule is List<Object?>) {
      return [for (final item in rule) apply(item, data)];
    }
    if (rule is! Map<String, Object?> || rule.length != 1) {
      return rule;
    }

    final entry = rule.entries.first;
    final op = entry.key;
    final rawArgs = entry.value;
    final args = rawArgs is List<Object?> ? rawArgs : <Object?>[rawArgs];

    return switch (op) {
      'var' => _evalVar(args, data),
      '==' => _looseEquals(_evalArg(args, 0, data), _evalArg(args, 1, data)),
      '===' => _evalArg(args, 0, data) == _evalArg(args, 1, data),
      '!=' => !_looseEquals(_evalArg(args, 0, data), _evalArg(args, 1, data)),
      '!==' => _evalArg(args, 0, data) != _evalArg(args, 1, data),
      '!' => !isTruthy(_evalArg(args, 0, data)),
      '!!' => isTruthy(_evalArg(args, 0, data)),
      'and' => _evalAnd(args, data),
      'or' => _evalOr(args, data),
      'in' => _evalIn(args, data),
      'if' || '?:' => _evalIf(args, data),
      '<' => _compareChain(args, data, (a, b) => a < b),
      '<=' => _compareChain(args, data, (a, b) => a <= b),
      '>' => _compareChain(args, data, (a, b) => a > b),
      '>=' => _compareChain(args, data, (a, b) => a >= b),
      'missing' => _evalMissing(args, data),
      _ => throw UnsupportedError('Unsupported JSON Logic operator: "$op"'),
    };
  }

  /// Evaluates [rule] against [data] and converts the result using JSON Logic truthiness.
  static bool applyBool(Object? rule, Map<String, Object?> data) =>
      isTruthy(apply(rule, data));

  /// Standard JSON Logic truthiness rules (matches `json-logic-js`).
  static bool isTruthy(Object? value) => switch (value) {
    null => false,
    final bool b => b,
    final num n => n != 0 && !n.isNaN,
    final String s => s.isNotEmpty,
    final List<Object?> list => list.isNotEmpty,
    _ => true,
  };

  static Object? _evalArg(
    List<Object?> args,
    int index,
    Map<String, Object?> data,
  ) => index < args.length ? apply(args[index], data) : null;

  static Object? _evalVar(List<Object?> args, Map<String, Object?> data) {
    final keyObj = args.isEmpty ? null : apply(args[0], data);
    final fallback = args.length > 1 ? apply(args[1], data) : null;
    if (keyObj == null || (keyObj is String && keyObj.isEmpty)) {
      return data;
    }
    final segments = keyObj.toString().split('.');
    Object? current = data;
    for (final seg in segments) {
      if (current is Map<String, Object?> && current.containsKey(seg)) {
        current = current[seg];
      } else if (current is List<Object?>) {
        final idx = int.tryParse(seg);
        if (idx != null && idx >= 0 && idx < current.length) {
          current = current[idx];
        } else {
          return fallback;
        }
      } else {
        return fallback;
      }
    }
    return current ?? fallback;
  }

  static Object? _evalAnd(List<Object?> args, Map<String, Object?> data) {
    Object? last;
    for (final arg in args) {
      last = apply(arg, data);
      if (!isTruthy(last)) return last;
    }
    return last;
  }

  static Object? _evalOr(List<Object?> args, Map<String, Object?> data) {
    Object? last;
    for (final arg in args) {
      last = apply(arg, data);
      if (isTruthy(last)) return last;
    }
    return last;
  }

  static bool _evalIn(List<Object?> args, Map<String, Object?> data) {
    final needle = _evalArg(args, 0, data);
    final haystack = _evalArg(args, 1, data);
    return switch (haystack) {
      final List<Object?> list => list.any((el) => _looseEquals(el, needle)),
      final String s when needle != null => s.contains(needle.toString()),
      _ => false,
    };
  }

  static Object? _evalIf(List<Object?> args, Map<String, Object?> data) {
    var i = 0;
    while (i < args.length - 1) {
      if (isTruthy(apply(args[i], data))) {
        return apply(args[i + 1], data);
      }
      i += 2;
    }
    return i < args.length ? apply(args[i], data) : null;
  }

  static bool _compareChain(
    List<Object?> args,
    Map<String, Object?> data,
    bool Function(num a, num b) comparator,
  ) {
    if (args.length < 2) return false;
    final nums = <num>[];
    for (final arg in args) {
      final v = _toNum(apply(arg, data));
      if (v == null) return false;
      nums.add(v);
    }
    for (var i = 0; i < nums.length - 1; i++) {
      if (!comparator(nums[i], nums[i + 1])) return false;
    }
    return true;
  }

  static List<String> _evalMissing(
    List<Object?> args,
    Map<String, Object?> data,
  ) {
    final missing = <String>[];
    final keys = args.length == 1 && args[0] is List<Object?>
        ? args[0] as List<Object?>
        : args;
    for (final k in keys) {
      final keyStr = apply(k, data)?.toString();
      if (keyStr == null) continue;
      final resolved = _evalVar([keyStr], data);
      if (resolved == null || (resolved is String && resolved.isEmpty)) {
        missing.add(keyStr);
      }
    }
    return missing;
  }

  static bool _looseEquals(Object? a, Object? b) {
    if (a == b) return true;
    if (a == null || b == null) return false;
    final na = _toNum(a);
    final nb = _toNum(b);
    if (na != null && nb != null) return na == nb;
    return a.toString() == b.toString();
  }

  static num? _toNum(Object? value) => switch (value) {
    final num n => n,
    final String s => num.tryParse(s),
    final bool b => b ? 1 : 0,
    _ => null,
  };
}
