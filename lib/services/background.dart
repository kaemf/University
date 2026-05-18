import 'package:workmanager/workmanager.dart';

import 'app_group.dart';
import 'cache.dart';
import 'notifications.dart';
import 'schedule_repository.dart';
import 'widget_sync.dart';

const _taskRefresh = 'ztu_refresh';

/// Background entrypoint. Runs in its own isolate (no UI), so it rebuilds
/// the repository from scratch. iOS throttles background execution heavily
/// (no exact timing guarantee); Android is more reliable.
@pragma('vm:entry-point')
void backgroundCallback() {
  Workmanager().executeTask((task, _) async {
    if (task == _taskRefresh) {
      await configureWidgetAppGroup();
      final repo = ScheduleRepository();
      final result = await repo.refresh();
      if (result == RefreshResult.updated &&
          repo.lastChangeSummary != null) {
        await Notifications.notifyScheduleChanged(repo.lastChangeSummary);
      }
      final cache = Cache();
      await WidgetSync.push(
        await cache.loadSchedule(),
        weekFlip: await cache.parityFlip(),
        filterEnabled: await cache.filterEnabled(),
        selected: await cache.selectedSubjects(),
      );
    }
    return true;
  });
}

class Background {
  static Future<void> init() async {
    await Workmanager().initialize(backgroundCallback);
    await Workmanager().registerPeriodicTask(
      _taskRefresh,
      _taskRefresh,
      frequency: const Duration(hours: 3),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }
}
