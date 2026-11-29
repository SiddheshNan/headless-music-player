import 'package:flutter/services.dart';
import 'package:forui/forui.dart';

/// Color tokens derived from the web UI's `player-dark` and `player-light` OKLCH themes.
abstract final class PlayerPalette {
  // Dark palette (default, matching `player-dark`)
  static const darkBackground = Color(0xFF141519); // oklch(17% 0.006 270)
  static const darkCard = Color(0xFF1B1C22); // oklch(20.5% 0.007 270)
  static const darkSurfaceElevated = Color(0xFF23252D);
  static const darkBorder = Color(0xFF2C2E36); // oklch(27% 0.008 270)
  static const darkForeground = Color(0xFFEDEEF2); // oklch(94% 0.004 270)
  static const darkMutedForeground = Color(0xFF9397A5);
  static const darkPrimary = Color(0xFF5FDCAE); // oklch(78% 0.14 165)
  static const darkPrimaryForeground = Color(0xFF0E2B20);
  static const darkWarning = Color(0xFFE8BA55);
  static const darkSuccess = Color(0xFF57D69D);
  static const darkError = Color(0xFFE56B5D);

  // Light palette (matching `player-light`)
  static const lightBackground = Color(0xFFFCFCFD);
  static const lightCard = Color(0xFFF5F6F8);
  static const lightSurfaceElevated = Color(0xFFECEEF2);
  static const lightBorder = Color(0xFFE0E2EA);
  static const lightForeground = Color(0xFF1E2028);
  static const lightMutedForeground = Color(0xFF686C7A);
  static const lightPrimary = Color(0xFF129E73);
  static const lightPrimaryForeground = Color(0xFFF8FFFC);
  static const lightWarning = Color(0xFFD98A1C);
  static const lightSuccess = Color(0xFF149E65);
  static const lightError = Color(0xFFD94436);
}

FColors _darkColors() => FColors(
  brightness: Brightness.dark,
  systemOverlayStyle: const SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: PlayerPalette.darkBackground,
    systemNavigationBarIconBrightness: Brightness.light,
  ),
  barrier: const Color(0x99000000),
  background: PlayerPalette.darkBackground,
  foreground: PlayerPalette.darkForeground,
  primary: PlayerPalette.darkPrimary,
  primaryForeground: PlayerPalette.darkPrimaryForeground,
  secondary: PlayerPalette.darkSurfaceElevated,
  secondaryForeground: PlayerPalette.darkForeground,
  muted: PlayerPalette.darkSurfaceElevated,
  mutedForeground: PlayerPalette.darkMutedForeground,
  destructive: PlayerPalette.darkError,
  destructiveForeground: const Color(0xFFFFF8F7),
  error: PlayerPalette.darkError,
  errorForeground: const Color(0xFFFFF8F7),
  card: PlayerPalette.darkCard,
  border: PlayerPalette.darkBorder,
);

FColors _lightColors() => FColors(
  brightness: Brightness.light,
  systemOverlayStyle: const SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: PlayerPalette.lightBackground,
    systemNavigationBarIconBrightness: Brightness.dark,
  ),
  barrier: const Color(0x44000000),
  background: PlayerPalette.lightBackground,
  foreground: PlayerPalette.lightForeground,
  primary: PlayerPalette.lightPrimary,
  primaryForeground: PlayerPalette.lightPrimaryForeground,
  secondary: PlayerPalette.lightSurfaceElevated,
  secondaryForeground: PlayerPalette.lightForeground,
  muted: PlayerPalette.lightSurfaceElevated,
  mutedForeground: PlayerPalette.lightMutedForeground,
  destructive: PlayerPalette.lightError,
  destructiveForeground: const Color(0xFFFFFFFF),
  error: PlayerPalette.lightError,
  errorForeground: const Color(0xFFFFFFFF),
  card: PlayerPalette.lightCard,
  border: PlayerPalette.lightBorder,
);

/// Builds the custom Forui theme matching Headless Player's design tokens.
FThemeData buildPlayerTheme(Brightness brightness) {
  final colors = brightness == Brightness.dark ? _darkColors() : _lightColors();
  return FThemeData(
    touch: true,
    debugLabel: brightness == Brightness.dark ? 'Player Dark Touch' : 'Player Light Touch',
    colors: colors,
  );
}
