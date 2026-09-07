import 'dart:math' as math;

/// The neutral colors that sit behind the brand color: backgrounds, surfaces,
/// text, borders, and the shimmer placeholder pair.
///
/// Split out from [ThemePalette] because every colored palette shares the same
/// slate neutrals — only the monochrome palette swaps them for a pure white
/// ground.
class Neutrals {
  const Neutrals({
    required this.backgroundLight,
    required this.backgroundDark,
    required this.surfaceLight,
    required this.surfaceDark,
    required this.textPrimaryLight,
    required this.textSecondaryLight,
    required this.textPrimaryDark,
    required this.textSecondaryDark,
    required this.borderLight,
    required this.borderDark,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  final int backgroundLight;
  final int backgroundDark;
  final int surfaceLight;
  final int surfaceDark;
  final int textPrimaryLight;
  final int textSecondaryLight;
  final int textPrimaryDark;
  final int textSecondaryDark;
  final int borderLight;
  final int borderDark;
  final int shimmerBase;
  final int shimmerHighlight;

  /// Blue-tinted grays, as shipped before palettes existed. Used by every
  /// colored palette.
  static const slate = Neutrals(
    backgroundLight: 0xFFF8FAFC,
    backgroundDark: 0xFF0F172A,
    surfaceLight: 0xFFFFFFFF,
    surfaceDark: 0xFF1E293B,
    textPrimaryLight: 0xFF0F172A,
    textSecondaryLight: 0xFF64748B,
    textPrimaryDark: 0xFFF1F5F9,
    textSecondaryDark: 0xFF94A3B8,
    borderLight: 0xFFE2E8F0,
    borderDark: 0xFF334155,
    shimmerBase: 0xFFE2E8F0,
    shimmerHighlight: 0xFFF1F5F9,
  );

  /// A pure white ground with hueless grays.
  static const mono = Neutrals(
    backgroundLight: 0xFFFFFFFF,
    backgroundDark: 0xFF0A0A0A,
    surfaceLight: 0xFFFFFFFF,
    surfaceDark: 0xFF171717,
    textPrimaryLight: 0xFF111111,
    textSecondaryLight: 0xFF6B7280,
    textPrimaryDark: 0xFFF5F5F5,
    textSecondaryDark: 0xFFA3A3A3,
    borderLight: 0xFFE5E5E5,
    borderDark: 0xFF2E2E2E,
    shimmerBase: 0xFFEDEDED,
    shimmerHighlight: 0xFFF7F7F7,
  );
}

/// The color scheme a generated project is built around.
///
/// Chosen with `--color` (or in the wizard) and written verbatim into the
/// project's `app/theme/app_colors.dart`, so the generated code stays plain
/// constants a designer can keep editing by hand afterwards.
///
/// Colors are `0xAARRGGBB` ints rather than `Color` objects because this
/// package is a plain Dart CLI and cannot import Flutter.
class ThemePalette {
  const ThemePalette({
    required this.id,
    required this.title,
    required this.description,
    required this.primary,
    required this.primaryLight,
    required this.primaryDark,
    required this.swatch,
    required this.onPrimary,
    required this.primaryDarkMode,
    required this.onPrimaryDarkMode,
    required this.secondary,
    required this.secondaryLight,
    required this.secondaryDark,
    this.neutrals = Neutrals.slate,
  });

  /// Derives a full palette from a single [seed] color.
  ///
  /// Tints and shades are straight lerps toward white and black, and the
  /// secondary is the seed's hue rotated 40°, which is what produces the
  /// blue/violet pairing this template shipped with originally.
  factory ThemePalette.fromSeed({
    required int seed,
    String? id,
    String? title,
    String? description,
    Neutrals neutrals = Neutrals.slate,
  }) {
    final secondary = _rotateHue(seed, 40);
    // A near-black seed would be invisible on a dark scaffold, so the dark
    // theme uses a lifted version of it instead.
    final darkPrimary = _luminance(seed) < 0.15 ? _lighten(seed, 0.75) : seed;
    final hex = hexOf(seed);

    return ThemePalette(
      id: id ?? hex,
      title: title ?? 'Custom',
      description: description ?? 'Custom seed color $hex',
      primary: seed,
      primaryLight: _lighten(seed, 0.35),
      primaryDark: _darken(seed, 0.20),
      swatch: {
        50: _lighten(seed, 0.95),
        100: _lighten(seed, 0.88),
        200: _lighten(seed, 0.74),
        300: _lighten(seed, 0.55),
        400: _lighten(seed, 0.32),
        500: _lighten(seed, 0.12),
        600: seed,
        700: _darken(seed, 0.15),
        800: _darken(seed, 0.30),
        900: _darken(seed, 0.45),
      },
      onPrimary: _readableOn(seed),
      primaryDarkMode: darkPrimary,
      onPrimaryDarkMode: _readableOn(darkPrimary),
      secondary: secondary,
      secondaryLight: _lighten(secondary, 0.35),
      secondaryDark: _darken(secondary, 0.25),
      neutrals: neutrals,
    );
  }

  final String id;
  final String title;
  final String description;

  /// Brand color used by the light theme.
  final int primary;
  final int primaryLight;
  final int primaryDark;

  /// The 50–900 ramp handed to `ThemeData.primarySwatch`.
  final Map<int, int> swatch;

  /// Foreground that stays readable on [primary].
  final int onPrimary;

  /// Brand color used by the dark theme, and its foreground.
  ///
  /// Separate from [primary] so a dark brand color (black, most obviously)
  /// can flip to its light counterpart instead of disappearing.
  final int primaryDarkMode;
  final int onPrimaryDarkMode;

  final int secondary;
  final int secondaryLight;
  final int secondaryDark;

  final Neutrals neutrals;

  /// `#rrggbb` form of [primary], for CLI output.
  String get hex => hexOf(primary);

  @override
  String toString() => title;

  // ── Named palettes ──────────────────────────────────────────────

  /// Black on white — the default.
  ///
  /// Hand-written rather than seeded: the dark theme has to invert to white
  /// on black, which no lerp from a single seed produces.
  static const mono = ThemePalette(
    id: 'mono',
    title: 'Monochrome',
    description: 'Black and white on a pure white background (default)',
    primary: 0xFF111111,
    primaryLight: 0xFF4D4D4D,
    primaryDark: 0xFF000000,
    swatch: {
      50: 0xFFF7F7F7,
      100: 0xFFE6E6E6,
      200: 0xFFCCCCCC,
      300: 0xFFB3B3B3,
      400: 0xFF808080,
      500: 0xFF4D4D4D,
      600: 0xFF333333,
      700: 0xFF1F1F1F,
      800: 0xFF141414,
      900: 0xFF0A0A0A,
    },
    onPrimary: 0xFFFFFFFF,
    primaryDarkMode: 0xFFFFFFFF,
    onPrimaryDarkMode: 0xFF111111,
    secondary: 0xFF6B7280,
    secondaryLight: 0xFF9CA3AF,
    secondaryDark: 0xFF4B5563,
    neutrals: Neutrals.mono,
  );

  /// The palette this template used through 2.0.x, kept exact.
  static const blue = ThemePalette(
    id: 'blue',
    title: 'Blue',
    description: 'Blue with a violet secondary (the pre-2.1 default)',
    primary: 0xFF2563EB,
    primaryLight: 0xFF60A5FA,
    primaryDark: 0xFF1D4ED8,
    swatch: {
      50: 0xFFEFF6FF,
      100: 0xFFDBEAFE,
      200: 0xFFBFDBFE,
      300: 0xFF93C5FD,
      400: 0xFF60A5FA,
      500: 0xFF3B82F6,
      600: 0xFF2563EB,
      700: 0xFF1D4ED8,
      800: 0xFF1E40AF,
      900: 0xFF1E3A8A,
    },
    onPrimary: 0xFFFFFFFF,
    primaryDarkMode: 0xFF2563EB,
    onPrimaryDarkMode: 0xFFFFFFFF,
    secondary: 0xFF7C3AED,
    secondaryLight: 0xFFA78BFA,
    secondaryDark: 0xFF5B21B6,
  );

  /// Every named palette, in CLI and wizard display order.
  static final List<ThemePalette> all = [
    mono,
    blue,
    ThemePalette.fromSeed(
      seed: 0xFF4F46E5,
      id: 'indigo',
      title: 'Indigo',
      description: 'Deep indigo',
    ),
    ThemePalette.fromSeed(
      seed: 0xFF0D9488,
      id: 'teal',
      title: 'Teal',
      description: 'Calm blue-green',
    ),
    ThemePalette.fromSeed(
      seed: 0xFF16A34A,
      id: 'green',
      title: 'Green',
      description: 'Fresh green',
    ),
    ThemePalette.fromSeed(
      seed: 0xFF7C3AED,
      id: 'purple',
      title: 'Purple',
      description: 'Vivid violet',
    ),
    ThemePalette.fromSeed(
      seed: 0xFFEA580C,
      id: 'orange',
      title: 'Orange',
      description: 'Warm orange',
    ),
    ThemePalette.fromSeed(
      seed: 0xFFDC2626,
      id: 'red',
      title: 'Red',
      description: 'Bold red',
    ),
  ];

  /// Spellings a user is likely to reach for instead of the canonical id.
  static const Map<String, String> _aliases = {
    'monochrome': 'mono',
    'black': 'mono',
    'blackandwhite': 'mono',
    'black-and-white': 'mono',
    'bw': 'mono',
    'grayscale': 'mono',
    'greyscale': 'mono',
    'gray': 'mono',
    'grey': 'mono',
    'white': 'mono',
    'violet': 'purple',
  };

  /// Looks up a named palette by [id] or alias, or returns `null`.
  static ThemePalette? byId(String id) {
    final key = id.trim().toLowerCase();
    final resolved = _aliases[key] ?? key;
    for (final palette in all) {
      if (palette.id == resolved) return palette;
    }
    return null;
  }

  /// Resolves a `--color` value: a named palette, or a hex code such as
  /// `#2563eb`, `2563eb`, `0xFF2563EB`, or the shorthand `#4af`.
  ///
  /// Returns `null` when [raw] is neither, so the caller can report a usage
  /// error listing the valid names.
  static ThemePalette? parse(String raw) {
    final named = byId(raw);
    if (named != null) return named;
    final seed = tryParseHex(raw);
    return seed == null ? null : ThemePalette.fromSeed(seed: seed);
  }

  /// Parses a hex color into `0xAARRGGBB`, or returns `null` if [raw] is not
  /// one. Any alpha in the input is discarded — theme colors are opaque.
  static int? tryParseHex(String raw) {
    var value = raw.trim().toLowerCase();
    if (value.startsWith('#')) {
      value = value.substring(1);
    } else if (value.startsWith('0x')) {
      value = value.substring(2);
    }
    if (value.isEmpty || !RegExp(r'^[0-9a-f]+$').hasMatch(value)) return null;

    if (value.length == 3) {
      value = value.split('').map((digit) => '$digit$digit').join();
    } else if (value.length == 8) {
      value = value.substring(2);
    }
    if (value.length != 6) return null;

    return 0xFF000000 | int.parse(value, radix: 16);
  }

  /// `#rrggbb` form of an `0xAARRGGBB` int.
  static String hexOf(int argb) =>
      '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  /// `0xAARRGGBB` literal form, as written into generated Dart.
  static String literalOf(int argb) =>
      '0x${argb.toRadixString(16).toUpperCase().padLeft(8, '0')}';

  // ── Color math ──────────────────────────────────────────────────

  static int _lighten(int argb, double amount) => _mix(argb, 0xFFFFFF, amount);

  static int _darken(int argb, double amount) => _mix(argb, 0x000000, amount);

  /// Mixes [argb] [amount] of the way toward [rgb], keeping full opacity.
  static int _mix(int argb, int rgb, double amount) {
    int channel(int shift) {
      final from = (argb >> shift) & 0xFF;
      final to = (rgb >> shift) & 0xFF;
      return (from + (to - from) * amount).round().clamp(0, 255);
    }

    return 0xFF000000 | (channel(16) << 16) | (channel(8) << 8) | channel(0);
  }

  /// Perceived brightness of [argb], 0 (black) to 1 (white).
  static double _luminance(int argb) {
    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;
    return (0.299 * r + 0.587 * g + 0.114 * b) / 255;
  }

  /// Near-black or white, whichever reads better on top of [argb].
  static int _readableOn(int argb) =>
      _luminance(argb) > 0.55 ? 0xFF111111 : 0xFFFFFFFF;

  /// Rotates [argb]'s hue by [degrees], preserving saturation and lightness.
  static int _rotateHue(int argb, double degrees) {
    final r = ((argb >> 16) & 0xFF) / 255;
    final g = ((argb >> 8) & 0xFF) / 255;
    final b = (argb & 0xFF) / 255;

    final max = math.max(r, math.max(g, b));
    final min = math.min(r, math.min(g, b));
    final lightness = (max + min) / 2;
    final delta = max - min;

    // Gray has no hue to rotate.
    if (delta == 0) return argb;

    final saturation =
        lightness > 0.5 ? delta / (2 - max - min) : delta / (max + min);

    double hue;
    if (max == r) {
      hue = ((g - b) / delta) % 6;
    } else if (max == g) {
      hue = (b - r) / delta + 2;
    } else {
      hue = (r - g) / delta + 4;
    }
    hue = (hue * 60 + degrees) % 360;
    if (hue < 0) hue += 360;

    return _fromHsl(hue, saturation, lightness);
  }

  static int _fromHsl(double hue, double saturation, double lightness) {
    final c = (1 - (2 * lightness - 1).abs()) * saturation;
    final x = c * (1 - ((hue / 60) % 2 - 1).abs());
    final m = lightness - c / 2;

    double r;
    double g;
    double b;
    if (hue < 60) {
      r = c;
      g = x;
      b = 0;
    } else if (hue < 120) {
      r = x;
      g = c;
      b = 0;
    } else if (hue < 180) {
      r = 0;
      g = c;
      b = x;
    } else if (hue < 240) {
      r = 0;
      g = x;
      b = c;
    } else if (hue < 300) {
      r = x;
      g = 0;
      b = c;
    } else {
      r = c;
      g = 0;
      b = x;
    }

    int channel(double value) => ((value + m) * 255).round().clamp(0, 255);

    return 0xFF000000 | (channel(r) << 16) | (channel(g) << 8) | channel(b);
  }
}
