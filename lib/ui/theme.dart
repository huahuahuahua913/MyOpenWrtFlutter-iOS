import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// iOS 26 Liquid Glass 风格主题。
///
/// Flutter 无法直接调用 SwiftUI 的原生 `glassEffect`，这里用
/// BackdropFilter（模糊 + 饱和度提升）叠加渐变填充、镜面高光描边
/// 来还原液态玻璃的通透感与边缘折射高光；悬浮导航、卡片、按钮
/// 共用同一套材质参数，保证整站质感一致。
class AppTheme {
  const AppTheme._();

  /// iOS 系统蓝（浅色 / 深色）。
  static const primary = Color(0xFF007AFF);
  static const primaryDark = Color(0xFF0A84FF);
  static const secondary = Color(0xFFAF52DE);
  static const accent = Color(0xFF00C7BE);
  static const success = Color(0xFF34C759);
  static const danger = Color(0xFFFF3B30);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: isDark ? primaryDark : primary,
          secondary: secondary,
          tertiary: accent,
        );
    final capsule = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(999),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      // iOS 没有水波纹：点按反馈交给玻璃高亮与缩放动画。
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.white.withValues(alpha: isDark ? 0.06 : 0.18),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          shape: capsule,
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          shape: capsule,
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.22)
                : Colors.white.withValues(alpha: 0.9),
          ),
          backgroundColor: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.45),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          shape: capsule,
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? success
              : (isDark
                    ? Colors.white.withValues(alpha: 0.16)
                    : Colors.black.withValues(alpha: 0.12)),
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      chipTheme: ChipThemeData(
        shape: capsule,
        side: BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.85),
        ),
        backgroundColor: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.5),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark
            ? const Color(0xFF1C1C22).withValues(alpha: 0.92)
            : Colors.white.withValues(alpha: 0.88),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: 0.9),
          ),
        ),
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark
            ? const Color(0xFF1C1C22).withValues(alpha: 0.94)
            : Colors.white.withValues(alpha: 0.92),
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        showDragHandle: true,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: 0.07)
            : Colors.white.withValues(alpha: 0.55),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
          fontSize: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.9),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.9),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? const Color(0xFF2C2C34).withValues(alpha: 0.92)
            : const Color(0xFF1C1C22).withValues(alpha: 0.88),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.35),
        thickness: 0.7,
        space: 1,
      ),
      cupertinoOverrideTheme: CupertinoThemeData(
        primaryColor: scheme.primary,
        brightness: brightness,
      ),
    );
  }

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// 液态玻璃的背景滤镜：强模糊 + 饱和度提升，
  /// 让透过玻璃看到的背景色更鲜活，接近原生材质的折射感。
  static ImageFilter glassFilter({
    double sigma = 22,
    double saturation = 1.55,
  }) {
    final s = saturation;
    // 饱和度矩阵（Rec. 709 亮度权重）。
    const lr = 0.2126, lg = 0.7152, lb = 0.0722;
    // ImageFilter.matrix 需要 4x4 列主序矩阵。
    final matrix = Float64List.fromList(<double>[
      lr * (1 - s) + s,
      lr * (1 - s),
      lr * (1 - s),
      0,
      lg * (1 - s),
      lg * (1 - s) + s,
      lg * (1 - s),
      0,
      lb * (1 - s),
      lb * (1 - s),
      lb * (1 - s) + s,
      0,
      0,
      0,
      0,
      1,
    ]);
    return ImageFilter.compose(
      outer: ImageFilter.matrix(matrix),
      inner: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
    );
  }

  /// 玻璃填充渐变：左上更亮、右下更透，模拟光线在玻璃表面的走向。
  static LinearGradient glassGradient(BuildContext context) {
    final dark = isDark(context);
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: dark
          ? [
              Colors.white.withValues(alpha: 0.14),
              Colors.white.withValues(alpha: 0.05),
              Colors.white.withValues(alpha: 0.09),
            ]
          : [
              Colors.white.withValues(alpha: 0.72),
              Colors.white.withValues(alpha: 0.38),
              Colors.white.withValues(alpha: 0.55),
            ],
      stops: const [0, 0.55, 1],
    );
  }

  /// 玻璃填充色（无法用渐变的场合）。
  static Color glassFill(BuildContext context) => isDark(context)
      ? Colors.white.withValues(alpha: 0.08)
      : Colors.white.withValues(alpha: 0.5);

  /// 玻璃描边色：模拟液态玻璃边缘的镜面高光。
  static Color glassBorder(BuildContext context) => isDark(context)
      ? Colors.white.withValues(alpha: 0.22)
      : Colors.white.withValues(alpha: 0.95);

  static Color textSecondary(BuildContext context) =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  /// 页面背景渐变。液态玻璃需要有色彩的背景才能显出通透感，
  /// 所以底色比普通毛玻璃更鲜活一些。
  static List<Color> backgroundGradient(BuildContext context) => isDark(context)
      ? const [Color(0xFF05070F), Color(0xFF0D1424), Color(0xFF070B16)]
      : const [Color(0xFFDCE9FF), Color(0xFFF4F7FF), Color(0xFFDFF6F1)];

  static List<BoxShadow> softShadow(BuildContext context) => [
    BoxShadow(
      color: isDark(context)
          ? Colors.black.withValues(alpha: 0.28)
          : const Color(0xFF2E4A7A).withValues(alpha: 0.14),
      blurRadius: 30,
      offset: const Offset(0, 14),
    ),
  ];
}

/// 液态玻璃背后的彩色光晕背景。
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: AppTheme.backgroundGradient(context),
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            _blob(
              const Alignment(1.05, -0.95),
              const Color(0xFF0A84FF).withValues(alpha: dark ? 0.42 : 0.5),
              340,
            ),
            _blob(
              const Alignment(-1.1, -0.25),
              const Color(0xFF64D2FF).withValues(alpha: dark ? 0.26 : 0.45),
              300,
            ),
            _blob(
              const Alignment(-0.85, 0.95),
              const Color(0xFFBF5AF2).withValues(alpha: dark ? 0.3 : 0.4),
              360,
            ),
            _blob(
              const Alignment(1.1, 0.85),
              const Color(0xFF30D158).withValues(alpha: dark ? 0.18 : 0.32),
              300,
            ),
          ],
        ),
      ),
    );
  }

  Widget _blob(Alignment alignment, Color color, double size) {
    return Align(
      alignment: alignment,
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
      ),
    );
  }
}
