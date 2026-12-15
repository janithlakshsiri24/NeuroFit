V pick<V>(Map<String, dynamic> json, List<String> keys, V fallback) {
  for (final key in keys) {
    if (json.containsKey(key) && json[key] != null) {
      return json[key] as V;
    }
  }
  return fallback;
}

int pickInt(Map<String, dynamic> json, List<String> keys) {
  return pick<int>(json, keys, 0);
}

double pickDouble(Map<String, dynamic> json, List<String> keys) {
  return (pick<num>(json, keys, 0)).toDouble();
}

String pickString(Map<String, dynamic> json, List<String> keys,
    {String fallback = ''}) {
  return pick<String>(json, keys, fallback);
}
