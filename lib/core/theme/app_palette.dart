import 'package:flutter/material.dart';

/// Ilovaning yorug' / qorong'i rejimi uchun umumiy ranglar.
///
/// MaterialApp har doim yorug' ThemeData'da qoladi: ko'p sahifalar ranglarni
/// qattiq yozgan, `Brightness.dark` ularda rangi berilmagan matnlarni oq
/// qilib, oq fonda ko'rinmas qilib qo'yadi. Shuning uchun qorong'i rejim
/// shu palitra orqali faqat unga moslashtirilgan sahifalarda qo'llanadi.
///
/// [isDark] ni [AppBloc] yangilaydi; sahifa `BlocBuilder<AppBloc, AppState>`
/// ichida qurilsa, rejim almashganda o'zi qayta chiziladi.
class AppPalette {
  AppPalette._();

  static bool isDark = false;

  // Rejimga bog'liq bo'lmagan ranglar
  static const Color midnight = Color(0xFF0B0D14);
  static const Color ink = Color(0xFF0B0D14);
  static const Color muted = Color(0xFF8A8F98);
  static const Color accent = Color(0xFFFF5A1F);

  /// Sahifa foni (och varaq)
  static Color get sheet =>
      isDark ? const Color(0xFF111318) : const Color(0xFFF5F5F7);

  /// Karta / plitka foni
  static Color get surface =>
      isDark ? const Color(0xFF1B1E25) : Colors.white;

  /// Karta ustidagi asosiy matn va ikonkalar
  static Color get text => isDark ? Colors.white : ink;

  /// [text] rangidagi fon ustidagi matn (masalan, qora/oq tugma)
  static Color get onText => isDark ? ink : Colors.white;

  /// Ingichka ajratuvchi chiziqlar
  static Color get hairline =>
      isDark ? const Color(0xFF2A2D36) : const Color(0xFFEDEDF0);

  /// Ikonka qutilari foni
  static Color get iconBg =>
      isDark ? const Color(0xFF262932) : const Color(0xFFF1F1F4);

  /// Progress chiziqlari izi
  static Color get track =>
      isDark ? const Color(0xFF2C303A) : const Color(0xFFE8E8EC);

  /// Qora plitkalar qorong'i fonda ajralib turishi uchun ramka
  static BorderSide get darkTileSide => isDark
      ? BorderSide(color: Colors.white.withOpacity(0.08))
      : BorderSide.none;
}
