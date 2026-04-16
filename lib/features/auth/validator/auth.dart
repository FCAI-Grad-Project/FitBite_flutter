class AuthValidators {
  AuthValidators._();

  // ── Email ─────────────────────────────────────────────────
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return ' Wrong email or password';
    }
    if (!RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return ' Wrong email or password';
    }
    return null;
  }

  // ── Password ───────────────────────────────────────────────
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return ' Wrong email or password';
    }
    if (value.length < 8) {
      return ' Wrong email or password';
    }
    return null;
  }

  // ── Confirm Password ───────────────────────────────────────
  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return ' Wrong email or password';
    }
    if (value.length < 8) {
      return ' Wrong email or password';
    }
    if (value != password) {
      return ' Wrong email or password';
    }
    return null;
  }

  // ── Name ───────────────────────────────────────────────────
  static String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return ' Wrong email or password';
    }
    if (value.trim().length < 2) {
      return ' Wrong email or password';
    }
    return null;
  }
}