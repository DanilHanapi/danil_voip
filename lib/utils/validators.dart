class Validators {
  static String? validateExtension(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ekstensi diperlukan';
    }
    if (!RegExp(r'^\d{2,20}$').hasMatch(value.trim())) {
      return 'Gunakan angka 2-20 digit';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Password diperlukan';
    }
    if (value.length < 4) {
      return 'Password minimal 4 karakter';
    }
    return null;
  }

  static String? validateServer(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'IP Server diperlukan';
    }
    if (!RegExp(r'^([0-9]{1,3}\.){3}[0-9]{1,3}$').hasMatch(value.trim())) {
      return 'Gunakan format IP yang valid';
    }
    return null;
  }
}

