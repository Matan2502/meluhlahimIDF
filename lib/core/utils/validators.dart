class Validators {
  static String? username(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'נא להזין שם משתמש';
    if (value.length < 2) return 'שם קצר מדי';
    if (value.length > 20) return 'שם ארוך מדי (עד 20)';
    return null;
  }

  static String? email(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'נא להזין אימייל';
    final re = RegExp(r'^[\w.\-+]+@[\w\-]+\.[\w.\-]+$');
    if (!re.hasMatch(value)) return 'אימייל לא תקין';
    return null;
  }

  static String? password(String? v) {
    final value = v ?? '';
    if (value.isEmpty) return 'נא להזין סיסמה';
    if (value.length < 6) return 'סיסמה חייבת לפחות 6 תווים';
    return null;
  }

  static String? required(String? v, {String field = 'שדה'}) {
    if ((v ?? '').trim().isEmpty) return 'נא למלא $field';
    return null;
  }
}
