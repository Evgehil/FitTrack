typedef Json = Map<String, dynamic>;

List<T> readJsonList<T>(Object? value, T Function(Json) parse) {
  return (value as List<dynamic>).cast<Json>().map(parse).toList();
}
