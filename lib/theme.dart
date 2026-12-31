import 'package:material_ui/material_ui.dart';

/// The app palette for one brightness. The home screen widgets use the same
/// colors: android/app/src/main/res/values/colors.xml and values-night.
class AppColors {
  final Color background;
  final Color card;
  final Color text;
  final Color textSecondary;
  final Color textMuted;
  final Color track;
  final Color empty;
  final Color grip;
  final Color drawer;
  final Color primary;
  final Color onPrimary;
  final Color segment;

  const AppColors._({
    required this.background,
    required this.card,
    required this.text,
    required this.textSecondary,
    required this.textMuted,
    required this.track,
    required this.empty,
    required this.grip,
    required this.drawer,
    required this.primary,
    required this.onPrimary,
    required this.segment,
  });

  static const green = Color(0xFF10B981);
  static const yellow = Color(0xFFF59E0B);
  static const red = Color(0xFFEF4444);
  static const blue = Color(0xFF3B82F6);

  static const light = AppColors._(
    background: Color(0xFFF7F8FA),
    card: Color(0xFFFFFFFF),
    text: Color(0xFF1A1A2E),
    textSecondary: Color(0xFF6B7280),
    textMuted: Color(0xFF9CA3AF),
    track: Color(0xFFF3F4F6),
    empty: Color(0xFFE5E7EB),
    grip: Color(0xFFD0D5DD),
    drawer: Color(0xFF1A1A2E),
    primary: Color(0xFF1A1A2E),
    onPrimary: Color(0xFFFFFFFF),
    segment: Color(0xFFFFFFFF),
  );

  static const dark = AppColors._(
    background: Color(0xFF10101C),
    card: Color(0xFF1C1C2C),
    text: Color(0xFFF3F4F6),
    textSecondary: Color(0xFFA9AEBB),
    textMuted: Color(0xFF8B91A0),
    track: Color(0xFF2B2B40),
    empty: Color(0xFF3B3B54),
    grip: Color(0xFF4B4B66),
    drawer: Color(0xFF2B2B44),
    primary: Color(0xFFECEDF5),
    onPrimary: Color(0xFF1A1A2E),
    segment: Color(0xFF3B3B54),
  );

  static AppColors of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

/// Build the app theme for one brightness
ThemeData buildTheme(Brightness brightness) {
  final colors =
      brightness == Brightness.dark ? AppColors.dark : AppColors.light;
  return ThemeData(
    fontFamily: 'Inter',
    scaffoldBackgroundColor: colors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF1A1A2E),
      brightness: brightness,
    ),
  );
}

/// The solid and gradient end colors for a health value
(Color, Color) healthColors(double health) {
  if (health >= 100) return (AppColors.blue, const Color(0xFF60A5FA));
  if (health >= 70) return (AppColors.green, const Color(0xFF34D399));
  if (health >= 40) return (AppColors.yellow, const Color(0xFFFBBF24));
  return (AppColors.red, const Color(0xFFF87171));
}
