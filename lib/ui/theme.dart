import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Premium dark palette. The "glass" look is faked with translucent fills +
/// light borders + soft colour blobs — NO BackdropFilter (that was the lag
/// source: it forces a full-screen saveLayer every frame). Alpha compositing
/// alone is cheap and keeps the same vibe.
class AppColors {
  static const bg0 = Color(0xFF070A14);
  static const bg1 = Color(0xFF101634);
  static const bg2 = Color(0xFF1A1240);

  static const accentA = Color(0xFF5B8CFF);
  static const accentB = Color(0xFF9B6BFF);

  static const textPrimary = Color(0xFFF3F5FF);
  static const textMuted = Color(0xFF98A0C8);

  static final glassFill = Colors.white.withValues(alpha: 0.06);
  static final glassFillStrong = Colors.white.withValues(alpha: 0.10);
  static final glassStroke = Colors.white.withValues(alpha: 0.13);

  static const accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentA, accentB],
  );

  /// Subtle top-down sheen layered over glass surfaces.
  static final sheen = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Colors.white.withValues(alpha: 0.08),
      Colors.white.withValues(alpha: 0.0),
    ],
  );
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bg0,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accentA,
      secondary: AppColors.accentB,
      surface: AppColors.bg1,
    ),
  );
  return base.copyWith(
    textTheme: GoogleFonts.manropeTextTheme(base.textTheme).apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    ),
  );
}

/// Gradient base + two soft radial colour blobs. Blobs are plain Containers
/// with a RadialGradient (already soft) — no blur filter needed.
class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.bg0, AppColors.bg1, AppColors.bg2],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: SizedBox.expand(),
        ),
        Positioned(
          top: -130,
          right: -100,
          child: _Blob(AppColors.accentB.withValues(alpha: 0.30)),
        ),
        Positioned(
          bottom: -150,
          left: -120,
          child: _Blob(AppColors.accentA.withValues(alpha: 0.24)),
        ),
        child,
      ],
    );
  }
}

class _Blob extends StatelessWidget {
  final Color color;
  const _Blob(this.color);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: 340,
        height: 340,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
