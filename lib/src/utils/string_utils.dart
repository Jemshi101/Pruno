class StringUtils {
  static bool isNotNullAndEmpty(String? value) {
    return value != null && value.isNotEmpty && value != 'null';
  }

  static bool isNullOrEmpty(String? value) {
    return value == null || value.isEmpty || value == 'null';
  }
}
