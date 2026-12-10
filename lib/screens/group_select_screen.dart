import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/group_info.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import '../widgets/glass.dart';

class GroupSelectScreen extends StatefulWidget {
  final bool allowBack;
  const GroupSelectScreen({super.key, this.allowBack = false});

  @override
  State<GroupSelectScreen> createState() => _GroupSelectScreenState();
}

class _GroupSelectScreenState extends State<GroupSelectScreen> {
  final _query = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AppState>().loadGroups();
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _pick(int id, {String? name}) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    await context.read<AppState>().selectGroup(id, name: name);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (widget.allowBack) {
      Navigator.pop(context);
    }
  }

  void _submitText(List<GroupInfo> groups, List<GroupInfo> filtered) {
    final raw = _query.text.trim();
    if (raw.isEmpty) return;

    final parsedId = int.tryParse(raw);
    if (parsedId != null && parsedId > 0) {
      GroupInfo? match;
      for (final g in groups) {
        if (g.id == parsedId) {
          match = g;
          break;
        }
      }
      _pick(parsedId, name: match?.name);
      return;
    }

    final q = raw.toLowerCase();
    for (final g in groups) {
      if (g.name.toLowerCase() == q) {
        _pick(g.id, name: g.name);
        return;
      }
    }
    if (filtered.length == 1) {
      _pick(filtered.first.id, name: filtered.first.name);
    }
  }

  List<GroupInfo> _filter(List<GroupInfo> groups, String raw) {
    final q = raw.trim().toLowerCase();
    if (q.isEmpty) return groups;
    return groups.where((g) {
      return g.name.toLowerCase().contains(q) ||
          g.id.toString() == q ||
          g.faculty.toLowerCase().contains(q) ||
          g.course.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: Consumer<AppState>(
            builder: (context, s, _) {
              final raw = _query.text.trim();
              final numericId = int.tryParse(raw);
              final filtered = _filter(s.groups, raw);
              GroupInfo? idMatch;
              if (numericId != null && numericId > 0) {
                for (final g in s.groups) {
                  if (g.id == numericId) {
                    idMatch = g;
                    break;
                  }
                }
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Row(
                      children: [
                        if (widget.allowBack) ...[
                          IconButton(
                            icon: const Icon(Icons.arrow_back_rounded),
                            onPressed: _submitting
                                ? null
                                : () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 4),
                        ],
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Вибір групи',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Введіть назву групи або її ID',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!widget.allowBack)
                          IconButton(
                            tooltip: 'Вийти',
                            icon: const Icon(Icons.logout_rounded),
                            onPressed: _submitting ? null : () => s.signOut(),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: TextField(
                      controller: _query,
                      enabled: !_submitting,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _submitText(s.groups, filtered),
                      decoration: InputDecoration(
                        hintText: 'Наприклад, КНм-25-1 або 459',
                        hintStyle: const TextStyle(color: AppColors.textMuted),
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppColors.textMuted),
                        suffixIcon: raw.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _query.clear();
                                  setState(() {});
                                },
                              ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.06),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.12)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(
                              color: AppColors.accentA, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  if (numericId != null && numericId > 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        radius: 18,
                        gradient: AppColors.accentGradient,
                        onTap: _submitting
                            ? null
                            : () => _pick(numericId, name: idMatch?.name),
                        child: Row(
                          children: [
                            const Icon(Icons.tag_rounded, color: Colors.white),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                idMatch != null
                                    ? 'Обрати ${idMatch.name} (ID $numericId)'
                                    : 'Відкрити розклад за ID $numericId',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const Icon(Icons.arrow_forward_rounded,
                                color: Colors.white),
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: _buildBody(s, filtered),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBody(AppState s, List<GroupInfo> filtered) {
    if (_submitting) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Завантаження розкладу...',
                style: TextStyle(color: AppColors.textMuted)),
          ],
        ),
      );
    }

    if (s.loadingGroups && s.groups.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Завантаження списку груп...',
                style: TextStyle(color: AppColors.textMuted)),
          ],
        ),
      );
    }

    if (s.groupsError != null && s.groups.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded,
                    size: 38, color: AppColors.textMuted),
                const SizedBox(height: 10),
                const Text(
                  'Не вдалося завантажити список груп, але ви можете ввести числовий ID групи вище.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => s.loadGroups(force: true),
                  child: const Text('Спробувати ще раз'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (filtered.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Групу не знайдено. Перевірте назву або введіть числовий ID.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final g = filtered[index];
        final isSelected = s.groupId == g.id;
        final meta = [
          if (g.course.isNotEmpty) g.course,
          if (g.faculty.isNotEmpty) g.faculty,
        ].join(' · ');

        return GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          radius: 18,
          stroke: isSelected ? AppColors.accentA : null,
          onTap: () => _pick(g.id, name: g.name),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      g.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accentA.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'ID ${g.id}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentA,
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
