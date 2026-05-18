import 'package:flutter/material.dart';

import '../ui/theme.dart';

/// Glass-look surface WITHOUT BackdropFilter: a translucent fill, a light
/// border and a faint diagonal sheen. Cheap (no saveLayer) but keeps the
/// frosted vibe over the gradient background.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur; // ignored, kept for call-site compatibility
  final Gradient? gradient;
  final Color? fill;
  final Color? stroke;
  final bool sheen;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.blur = 0,
    this.gradient,
    this.fill,
    this.stroke,
    this.sheen = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    Widget body = Padding(padding: padding, child: child);

    if (sheen && gradient == null) {
      body = Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: r,
                gradient: AppColors.sheen,
              ),
            ),
          ),
          body,
        ],
      );
    }

    final container = DecoratedBox(
      decoration: BoxDecoration(
        color: gradient == null ? (fill ?? AppColors.glassFill) : null,
        gradient: gradient,
        borderRadius: r,
        border: Border.all(color: stroke ?? AppColors.glassStroke, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: body,
    );

    if (onTap == null) {
      return ClipRRect(borderRadius: r, child: container);
    }
    return ClipRRect(
      borderRadius: r,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(borderRadius: r, onTap: onTap, child: container),
      ),
    );
  }
}

/// Segmented control with a sliding accent pill.
class GlassSegmented extends StatelessWidget {
  final List<String> items;
  final int index;
  final ValueChanged<int> onChanged;
  const GlassSegmented({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(5),
      radius: 20,
      sheen: false,
      child: LayoutBuilder(
        builder: (context, c) {
          final segW = c.maxWidth / items.length;
          return Stack(
            children: [
              AnimatedAlign(
                alignment: Alignment(
                  items.length == 1 ? 0 : -1 + 2 * index / (items.length - 1),
                  0,
                ),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                child: Container(
                  width: segW,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: AppColors.accentGradient,
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(i),
                        child: SizedBox(
                          height: 38,
                          child: Center(
                            child: Text(
                              items[i],
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: i == index
                                    ? Colors.white
                                    : AppColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
