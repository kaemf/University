import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/lesson.dart';
import '../services/lesson_status.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import '../widgets/glass.dart';
import '../widgets/lesson_tile.dart';
import 'settings_screen.dart';

const _weekdayNames = [
  'Понеділок',
  'Вівторок',
  'Середа',
  'Четвер',
  'П\'ятниця',
  'Субота',
  'Неділя',
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller = PageController();
  final GlobalKey _nowKey = GlobalKey();
  int _page = 0;
  Timer? _ticker;
  bool _scrolledToNow = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
        const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _go(int i) {
    setState(() => _page = i);
    _controller.animateToPage(i,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic);
  }

  void _maybeScrollToNow() {
    if (_scrolledToNow) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _nowKey.currentContext;
      if (ctx != null && !_scrolledToNow) {
        _scrolledToNow = true;
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          alignment: 0.12,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: Consumer<AppState>(
            builder: (context, s, _) {
              if (s.schedule != null && _page == 0) _maybeScrollToNow();
              return Column(
                children: [
                  _TopBar(
                    onRefresh: () => s.refresh(),
                    onSettings: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SettingsScreen()),
                    ),
                    onToggleFilter: () =>
                        s.setFilterEnabled(!s.filterEnabled),
                    filterOn: s.filterEnabled,
                    loading: s.status == LoadStatus.loading,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                    child: GlassSegmented(
                      items: const ['Сьогодні', 'Тиждень', 'Все'],
                      index: _page,
                      onChanged: _go,
                    ),
                  ),
                  Expanded(child: _body(context, s)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppState s) {
    if (s.status == LoadStatus.loading && s.schedule == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (s.schedule == null) {
      return _ErrorView(
        message: s.errorMessage ?? 'Немає даних',
        onRetry: () => s.refresh(),
      );
    }
    // Soft fade at the bottom so scrolling content doesn't end in a hard
    // cut against the screen edge.
    return ShaderMask(
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Colors.white, Colors.transparent],
        stops: [0.0, 0.95, 1.0],
      ).createShader(rect),
      blendMode: BlendMode.dstIn,
      child: PageView(
        controller: _controller,
        onPageChanged: (i) => setState(() => _page = i),
        children: [
          _TodayTomorrow(s, nowKey: _nowKey),
          _WeekView(s),
          _AllView(s),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final VoidCallback onRefresh;
  final VoidCallback onSettings;
  final VoidCallback onToggleFilter;
  final bool filterOn;
  final bool loading;
  const _TopBar({
    required this.onRefresh,
    required this.onSettings,
    required this.onToggleFilter,
    required this.filterOn,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 14, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEEE', 'uk')
                      .format(DateTime.now())
                      .toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormat('d MMMM', 'uk').format(DateTime.now()),
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          _IconBtn(
            icon: loading
                ? Icons.hourglass_top_rounded
                : Icons.refresh_rounded,
            onTap: onRefresh,
          ),
          const SizedBox(width: 10),
          _IconBtn(
            icon: filterOn
                ? Icons.filter_alt_rounded
                : Icons.filter_alt_off_rounded,
            onTap: onToggleFilter,
            active: filterOn,
          ),
          const SizedBox(width: 10),
          _IconBtn(icon: Icons.tune_rounded, onTap: onSettings),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  const _IconBtn(
      {required this.icon, required this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(10),
      radius: 14,
      onTap: onTap,
      gradient: active ? AppColors.accentGradient : null,
      sheen: !active,
      child: Icon(icon,
          size: 21,
          color: active ? Colors.white : AppColors.textPrimary),
    );
  }
}

class _DayGroup extends StatelessWidget {
  final String title;
  final String? tag;
  final bool today;
  final List<Lesson> lessons;
  final DateTime date;
  final bool live;

  /// Key attached to the lesson that is happening right now (today only),
  /// so the screen can auto-scroll to it on launch.
  final Key? nowKey;
  final int nowIndex;

  /// Force-highlight a given lesson index as "next" even when not live
  /// (used for tomorrow's first lesson when today is over).
  final int forcedNextIndex;

  const _DayGroup({
    required this.title,
    this.tag,
    this.today = false,
    required this.lessons,
    required this.date,
    required this.live,
    this.nowKey,
    this.nowIndex = -1,
    this.forcedNextIndex = -1,
  });

  @override
  Widget build(BuildContext context) {
    var nextIndex = forcedNextIndex;
    if (live) {
      final now = DateTime.now();
      for (var i = 0; i < lessons.length; i++) {
        if (lessonProgress(lessons[i], date, now).status ==
            LessonStatus.upcoming) {
          nextIndex = i;
          break;
        }
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
          child: Row(
            children: [
              if (today) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.accentA,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Text(
                title,
                style: const TextStyle(
                    fontSize: 19, fontWeight: FontWeight.w800),
              ),
              if (tag != null) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.accentA.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    tag!,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentA),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (lessons.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: GlassCard(
              child: Row(
                children: const [
                  Icon(Icons.beach_access_rounded,
                      color: AppColors.textMuted, size: 20),
                  SizedBox(width: 10),
                  Text('Пар немає',
                      style: TextStyle(color: AppColors.textMuted)),
                ],
              ),
            ),
          )
        else
          for (var i = 0; i < lessons.length; i++)
            Padding(
              key: i == nowIndex ? nowKey : null,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: LessonTile(
                lesson: lessons[i],
                date: date,
                live: live,
                isNext: i == nextIndex,
              )
                  .animate()
                  .fadeIn(duration: 300.ms, delay: (55 * i).ms)
                  .slideY(begin: 0.07, curve: Curves.easeOutCubic),
            ),
      ],
    );
  }
}

class _TodayTomorrow extends StatelessWidget {
  final AppState s;
  final Key nowKey;
  const _TodayTomorrow(this.s, {required this.nowKey});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final todayLessons = s.lessonsFor(today);

    var nowIndex = -1;
    var todayHasUpcoming = false;
    for (var i = 0; i < todayLessons.length; i++) {
      final st = lessonProgress(todayLessons[i], today, now).status;
      if (st == LessonStatus.current && nowIndex == -1) nowIndex = i;
      if (st == LessonStatus.upcoming) todayHasUpcoming = true;
    }
    final tomorrowLessons = s.lessonsFor(tomorrow);
    // If today is over (no current and no upcoming), the very next lesson is
    // tomorrow's first — give it the focus highlight.
    final tomorrowNext =
        (!todayHasUpcoming && nowIndex == -1 && tomorrowLessons.isNotEmpty)
            ? 0
            : -1;

    return ListView(
      padding: const EdgeInsets.only(bottom: 48),
      children: [
        _DayGroup(
          title: 'Сьогодні',
          tag: 'Тиждень ${s.weekNameFor(today)}',
          today: true,
          date: today,
          live: true,
          lessons: todayLessons,
          nowKey: nowKey,
          nowIndex: nowIndex,
        ),
        _DayGroup(
          title: 'Завтра',
          tag: 'Тиждень ${s.weekNameFor(tomorrow)}',
          date: tomorrow,
          live: false,
          lessons: tomorrowLessons,
          forcedNextIndex: tomorrowNext,
        ),
      ],
    );
  }
}

class _WeekView extends StatelessWidget {
  final AppState s;
  const _WeekView(this.s);

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return ListView(
      padding: const EdgeInsets.only(bottom: 48),
      children: [
        for (var i = 0; i < 6; i++)
          Builder(builder: (_) {
            final date = monday.add(Duration(days: i));
            final isToday = date.day == now.day &&
                date.month == now.month &&
                date.year == now.year;
            return _DayGroup(
              title: _weekdayNames[i],
              today: isToday,
              date: date,
              live: isToday,
              lessons: s.lessonsFor(date),
            );
          }),
      ],
    );
  }
}

class _AllView extends StatelessWidget {
  final AppState s;
  const _AllView(this.s);

  @override
  Widget build(BuildContext context) {
    final names = s.schedule!.weekNames;
    final ref = DateTime(2026, 1, 5);
    return ListView(
      padding: const EdgeInsets.only(bottom: 48),
      children: [
        for (final w in names) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 2),
            child: Text(
              w == '0' ? 'Тиждень 0 · окремі заходи' : 'Тиждень $w',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: AppColors.accentA,
              ),
            ),
          ),
          for (var wd = 1; wd <= 7; wd++)
            if (s.lessonsForWeekDay(w, wd).isNotEmpty)
              _DayGroup(
                title: _weekdayNames[wd - 1],
                date: ref.add(Duration(days: wd - 1)),
                live: false,
                lessons: s.lessonsForWeekDay(w, wd),
              ),
        ],
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 44, color: AppColors.textMuted),
            const SizedBox(height: 14),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Спробувати знову'),
            ),
          ],
        ),
      ),
    );
  }
}
