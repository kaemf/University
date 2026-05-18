import 'package:flutter/material.dart';

import '../models/lesson.dart';
import '../services/lesson_status.dart';
import '../ui/theme.dart';
import 'glass.dart';

IconData lessonTypeIcon(String type) {
  switch (lessonTypeKey(type)) {
    case 'lecture':
      return Icons.menu_book_rounded;
    case 'practice':
      return Icons.laptop_mac_rounded;
    case 'lab':
      return Icons.biotech_rounded;
    case 'seminar':
      return Icons.groups_rounded;
    case 'consult':
      return Icons.support_agent_rounded;
    case 'exam':
      return Icons.fact_check_rounded;
    default:
      return Icons.event_rounded;
  }
}

class LessonTile extends StatelessWidget {
  final Lesson lesson;
  final DateTime date;
  final bool live;

  /// This lesson is the next upcoming one today (softer highlight than the
  /// one currently in progress).
  final bool isNext;

  const LessonTile({
    super.key,
    required this.lesson,
    required this.date,
    required this.live,
    this.isNext = false,
  });

  @override
  Widget build(BuildContext context) {
    final lp = lessonProgress(lesson, date, DateTime.now());
    final status = live ? lp.status : LessonStatus.upcoming;
    final isCurrent = status == LessonStatus.current;
    final isPast = status == LessonStatus.past;
    final showNext = isNext && !isCurrent;

    final card = GlassCard(
      padding: const EdgeInsets.all(16),
      gradient: isCurrent ? AppColors.accentGradient : null,
      sheen: !isCurrent,
      fill: showNext ? AppColors.glassFillStrong : null,
      stroke: isCurrent
          ? Colors.white.withValues(alpha: 0.35)
          : (showNext ? AppColors.accentA.withValues(alpha: 0.55) : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TimeRail(
                pair: lesson.pairNumber,
                start: lesson.timeStart,
                end: lesson.timeEnd,
                current: isCurrent,
                next: showNext,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isCurrent || showNext) ...[
                      _Badge(
                        text: isCurrent
                            ? 'Зараз · залишилось ${humanDuration(lp.remaining)}'
                            : 'Наступна · через ${humanDuration(lp.remaining)}',
                        current: isCurrent,
                      ),
                      const SizedBox(height: 7),
                    ],
                    Text(
                      lesson.subject,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                        color: Colors.white,
                      ),
                    ),
                    if (lesson.type.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      _TypeChip(type: lesson.type, current: isCurrent),
                    ],
                    if (lesson.teacher.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _Meta(
                          icon: Icons.person_rounded,
                          text: lesson.teacher,
                          current: isCurrent),
                    ],
                    if (!isHiddenRoom(lesson.room)) ...[
                      const SizedBox(height: 4),
                      _Meta(
                          icon: Icons.place_rounded,
                          text: lesson.room,
                          current: isCurrent),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (isCurrent) ...[
            const SizedBox(height: 14),
            _Progress(value: lp.progress),
          ],
        ],
      ),
    );

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: isPast ? 0.45 : 1.0,
      child: card,
    );
  }
}

class _TimeRail extends StatelessWidget {
  final int pair;
  final String start;
  final String end;
  final bool current;
  final bool next;
  const _TimeRail({
    required this.pair,
    required this.start,
    required this.end,
    required this.current,
    this.next = false,
  });

  @override
  Widget build(BuildContext context) {
    final startColor = current
        ? Colors.white
        : (next ? AppColors.accentA : AppColors.textPrimary);
    final endColor = current
        ? Colors.white.withValues(alpha: 0.8)
        : AppColors.textMuted;
    return SizedBox(
      width: 62,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ПАРА $pair',
            style: TextStyle(
              fontSize: 9,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
              color: current
                  ? Colors.white.withValues(alpha: 0.75)
                  : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            start,
            style: TextStyle(
              fontSize: 22,
              height: 1.0,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              color: startColor,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Container(
                width: 8,
                height: 2,
                margin: const EdgeInsets.only(right: 5),
                color: endColor,
              ),
              Text(
                end,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: endColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final bool current;
  const _Badge({required this.text, required this.current});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: current
            ? Colors.white.withValues(alpha: 0.22)
            : AppColors.accentA.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: current ? Colors.white : AppColors.accentA,
          )),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String type;
  final bool current;
  const _TypeChip({required this.type, required this.current});

  @override
  Widget build(BuildContext context) {
    final fg = current ? Colors.white : AppColors.accentA;
    final bg = current
        ? Colors.white.withValues(alpha: 0.20)
        : AppColors.accentA.withValues(alpha: 0.16);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(lessonTypeIcon(type), size: 14, color: fg),
          const SizedBox(width: 6),
          Text(
            type,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fg),
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool current;
  const _Meta(
      {required this.icon, required this.text, required this.current});

  @override
  Widget build(BuildContext context) {
    final c =
        current ? Colors.white.withValues(alpha: 0.9) : AppColors.textMuted;
    return Row(
      children: [
        Icon(icon, size: 15, color: c),
        const SizedBox(width: 6),
        Expanded(
            child: Text(text, style: TextStyle(fontSize: 12.5, color: c))),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  final double value;
  const _Progress({required this.value});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              Container(
                  height: 7, color: Colors.white.withValues(alpha: 0.20)),
              FractionallySizedBox(
                widthFactor: v.clamp(0.0, 1.0),
                child: Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
