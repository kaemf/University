import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/cache.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import '../widgets/glass.dart';
import 'group_select_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: Consumer<AppState>(
            builder: (context, s, _) {
              final subjects = s.schedule?.subjects ?? const <String>[];
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 4),
                      const Text('Налаштування',
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 4),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.groups_rounded),
                          title: const Text('Група'),
                          subtitle: Text(
                            [
                              if ((s.groupName ?? s.schedule?.groupName ?? '')
                                  .isNotEmpty)
                                s.groupName ?? s.schedule!.groupName,
                              if (s.groupId != null) 'ID ${s.groupId}',
                            ].join(' · '),
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const GroupSelectScreen(allowBack: true),
                            ),
                          ),
                        ),
                        SwitchListTile(
                          title: const Text('Фільтр за предметами'),
                          subtitle: const Text(
                              'Показувати лише вибрані предмети',
                              style: TextStyle(
                                  color: AppColors.textMuted)),
                          value: s.filterEnabled,
                          onChanged: s.setFilterEnabled,
                        ),
                        SwitchListTile(
                          title: const Text('Поміняти Тиждень 1 ↔ 2'),
                          subtitle: const Text(
                              'Якщо поточний тиждень навпаки',
                              style: TextStyle(
                                  color: AppColors.textMuted)),
                          value: s.weekFlip,
                          onChanged: s.setWeekFlip,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(8, 0, 8, 8),
                    child: Text('Мої предмети',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted)),
                  ),
                  if (subjects.isEmpty)
                    const GlassCard(
                      child: Text('Спочатку завантажте розклад',
                          style:
                              TextStyle(color: AppColors.textMuted)),
                    )
                  else
                    GlassCard(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          for (final subj in subjects)
                            CheckboxListTile(
                              dense: true,
                              title: Text(subj,
                                  style: const TextStyle(fontSize: 13.5)),
                              value:
                                  s.selectedSubjects.contains(subj),
                              onChanged: (_) => s.toggleSubject(subj),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  GlassCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 4),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.bug_report_rounded),
                          title: const Text('Діагностика парсера'),
                          subtitle: const Text(
                              'Сирий HTML сторінки розкладу',
                              style: TextStyle(
                                  color: AppColors.textMuted)),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const RawHtmlScreen()),
                          ),
                        ),
                        ListTile(
                          leading: const Icon(Icons.logout_rounded,
                              color: Colors.redAccent),
                          title: const Text('Вийти',
                              style: TextStyle(
                                  color: Colors.redAccent)),
                          onTap: () async {
                            await s.signOut();
                            if (context.mounted) {
                              Navigator.pop(context);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class RawHtmlScreen extends StatelessWidget {
  const RawHtmlScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text('Сирий HTML',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800)),
                ],
              ),
              Expanded(
                child: FutureBuilder<String?>(
                  future: Cache().loadRawHtml(),
                  builder: (context, snap) {
                    if (snap.connectionState !=
                        ConnectionState.done) {
                      return const Center(
                          child: CircularProgressIndicator());
                    }
                    final html = snap.data;
                    if (html == null || html.isEmpty) {
                      return const Center(
                          child: Text('Кеш порожній'));
                    }
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: SelectableText(
                        html,
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 11),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
