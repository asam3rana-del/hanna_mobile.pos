import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Poori app ka ek hi palette (light ya dark) — Hanna Mobile "Sunset Orange & Gold".
/// Saari screens/widgets `ThemeManager.palette` se rang leti hain (Step 2 migration poori).
/// `AppColors` mein ab sirf `fade()` / `fadeDark()` helpers bache hain.
@immutable
class AppPalette {
  final Color bg, cardWhite, navy, teal, red, textDark, textMuted, border, amber, fieldFill;
  // AppColors se migrate hue extra rang. `navyInk` = navy jab text/icon/border ke tor par use ho (dark mode mein saaf dikhe);
  // `navy` sirf header/button jaisi surfaces ke liye.
  final Color navyInk, navyLight, tealDark, redDark, blue, orange, purple;
  final Color headerSubtitleColor, headerBadgeOverlay, savedHighlightBg;

  // Flat-minimal design system: har category ka soft "chip" background + matching icon/text rang.
  final Color flatPurpleBg, flatPurpleFg, flatCoralBg, flatCoralFg, flatBlueBg, flatBlueFg;
  final Color flatPinkBg, flatPinkFg, flatTealBg, flatTealFg, flatAmberBg, flatAmberFg;

  const AppPalette({
    required this.bg, required this.cardWhite, required this.navy, required this.teal, required this.red,
    required this.textDark, required this.textMuted, required this.border, required this.amber,
    required this.fieldFill, required this.headerSubtitleColor, required this.headerBadgeOverlay,
    required this.savedHighlightBg,
    required this.navyInk, required this.navyLight, required this.tealDark, required this.redDark,
    required this.blue, required this.orange, required this.purple,
    required this.flatPurpleBg, required this.flatPurpleFg, required this.flatCoralBg, required this.flatCoralFg,
    required this.flatBlueBg, required this.flatBlueFg, required this.flatPinkBg, required this.flatPinkFg,
    required this.flatTealBg, required this.flatTealFg, required this.flatAmberBg, required this.flatAmberFg,
  });
}

class ThemeManager {
  ThemeManager._();

  static const _keyDarkMode = 'dark_mode';

  // Hanna Mobile POS — "Sunset Orange & Gold" executive palette (HD premium, mobile shop ka tez aur saaf andaaz):
  // gehra burnt-orange / espresso surfaces + orange accent, gold hairlines, warm ivory (light) ya matte coal (dark).
  // Series mein alag pehchan: POS navy, Pharmacy teal, Installment violet, Fitness gold, Bakery mulberry,
  // Shoes cognac, Cloth emerald — Mobile orange.
  // NOTE: purane naam (navy / teal) wahi rakhe taake 70+ screens bina tabdeeli naya rang lein:
  //   navy  = header / button surface (gehra espresso-orange)   teal = main accent (orange)
  //   navyInk = navy jab text / icon ho (light: gehra bhoora-orange, dark: halka peach)
  static const light = AppPalette(
    bg: Color(0xFFF7F3EF), cardWhite: Color(0xFFFFFDFB), navy: Color(0xFF2B1307), teal: Color(0xFFD35F12),
    red: Color(0xFFCC3B2E), textDark: Color(0xFF26180F), textMuted: Color(0xFF7D6E64), border: Color(0xFFEBDFD5),
    amber: Color(0xFFC08412), fieldFill: Color(0xFFFAF5F1), headerSubtitleColor: Color(0xFFF6DCC8),
    headerBadgeOverlay: Color(0x26FFFFFF), savedHighlightBg: Color(0xFFFBE6D6),
    navyInk: Color(0xFF7A3510), navyLight: Color(0xFF5A2A10), tealDark: Color(0xFFA9470A), redDark: Color(0xFFA32D22),
    blue: Color(0xFF2F6FB0), orange: Color(0xFFD98A1C), purple: Color(0xFF6E4AA0),
    flatPurpleBg: Color(0xFFEEE8F6), flatPurpleFg: Color(0xFF5E3F8F), // lavender
    flatCoralBg: Color(0xFFFBE3DD), flatCoralFg: Color(0xFFB2331F), // laal (nuqsan / dena)
    flatBlueBg: Color(0xFFE3ECF4), flatBlueFg: Color(0xFF2B5D86), // slate (repairing)
    flatPinkBg: Color(0xFFF7E4EA), flatPinkFg: Color(0xFF9C2F55), // rani pink
    flatTealBg: Color(0xFFDFF1E7), flatTealFg: Color(0xFF1C7A4E), // hara (wusool / theek)
    flatAmberBg: Color(0xFFF8EDD4), flatAmberFg: Color(0xFF9A6A12), // gold
  );

  static const dark = AppPalette(
    bg: Color(0xFF110B08), cardWhite: Color(0xFF1C140F), navy: Color(0xFF2B1307), teal: Color(0xFFFF9447),
    red: Color(0xFFFF7D6B), textDark: Color(0xFFF7EFE9), textMuted: Color(0xFFAE9D92), border: Color(0xFF33251C),
    amber: Color(0xFFF0B54A), fieldFill: Color(0xFF231912), headerSubtitleColor: Color(0xFFF6DCC8),
    headerBadgeOverlay: Color(0x26FFFFFF), savedHighlightBg: Color(0xFF3B2213),
    navyInk: Color(0xFFFFC9A0), navyLight: Color(0xFF5A2A10), tealDark: Color(0xFFE5782C), redDark: Color(0xFFE0583F),
    blue: Color(0xFF7FB0E6), orange: Color(0xFFF2B45C), purple: Color(0xFFC3A6EC),
    flatPurpleBg: Color(0xFF2E2540), flatPurpleFg: Color(0xFFD7C6F2),
    flatCoralBg: Color(0xFF44211B), flatCoralFg: Color(0xFFF7BFA9),
    flatBlueBg: Color(0xFF1C2B38), flatBlueFg: Color(0xFFB9D3EA),
    flatPinkBg: Color(0xFF3D1C28), flatPinkFg: Color(0xFFF4B8CC),
    flatTealBg: Color(0xFF153528), flatTealFg: Color(0xFFA3E0BF),
    flatAmberBg: Color(0xFF3A2D12), flatAmberFg: Color(0xFFF2D38A),
  );

  /// Premium gradient (hero header / desktop top bar / screen header): gehra espresso -> burnt orange.
  static const heroTop = Color(0xFF1E0C04);
  static const heroBottom = Color(0xFF7A3008);

  /// Hero / gehre surfaces par accent (zari gold) aur us par likhne ka rang (sirf gehre background par).
  static const gold = Color(0xFFE3B861);
  static const goldSoft = Color(0xFFF4E3BC);
  static const onGold = Color(0xFF13190F);
  static const cream = Color(0xFFF3F1E6);

  /// Accent (palette.teal) wale button par likhne ka rang: light mode mein accent gehra (safed text),
  /// dark mode mein halka (gehra text).
  static Color get onAccent => isDark.value ? onGold : const Color(0xFFFFFFFF);

  /// MaterialApp is par listen karta hai — toggle par poori app dobara banti hai.
  static final ValueNotifier<bool> isDark = ValueNotifier<bool>(true); // Fitness jaisa: dark default

  static AppPalette get palette => isDark.value ? dark : light;

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    isDark.value = p.getBool(_keyDarkMode) ?? true;
  }

  static Future<void> setDarkMode(bool enabled) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_keyDarkMode, enabled);
    isDark.value = enabled;
  }

  /// Current setting ulat kar naya value wapas deta hai.
  static Future<bool> toggleDarkMode() async {
    final v = !isDark.value;
    await setDarkMode(v);
    return v;
  }
}
