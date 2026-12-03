**English** | [Українська](README.uk.md) | [Русский](README.ru.md)

# University (ZTU Schedule)

Cross-platform Flutter mobile client for the Zhytomyr Polytechnic State University (ZTU) lesson schedule, with native home-screen widgets for both iOS (WidgetKit) and Android (AppWidget).

## What It Does

- **Portal auth & HTML parsing:** signs in against the university portal with cookie persistence (`dio` + `cookie_jar`) and parses timetable pages (`html`) into typed `Lesson` records.
- **Offline-first cache:** stores credentials in OS secure storage (`flutter_secure_storage`) and caches parsed schedules locally (`shared_preferences`), tracking odd/even week parity (`week_parity.dart`).
- **Background sync & change detection:** periodically refreshes the timetable via `workmanager`, compares snapshots (`schedule_diff.dart`), and triggers local alerts (`flutter_local_notifications`) when lessons change or are about to start.
- **Native home-screen widgets:** pushes schedule snapshots from Flutter to native extensions via `home_widget`:
  - **iOS:** Swift WidgetKit extension (`ios/ScheduleWidget/ScheduleWidget.swift`) sharing data through App Group `group.ua.edu.ztu.ztuschedule`.
  - **Android:** Kotlin `AppWidgetProvider` (`ZtuWidgetProvider.kt`).
- **Cloud iOS builds without Xcode:** GitHub Actions workflow (`.github/workflows/ios-unsigned-ipa.yml`) builds unsigned `.ipa` packages for personal sideloading via SideStore (see [IOS_DEPLOY.md](IOS_DEPLOY.md)).

## Stack

- **Flutter / Dart** (`sdk: ^3.11.5`), Provider state management
- **Networking & parsing:** `dio`, `cookie_jar`, `dio_cookie_manager`, `html`, `connectivity_plus`
- **Storage & background:** `flutter_secure_storage`, `shared_preferences`, `workmanager`, `flutter_local_notifications`, `timezone`
- **Native widgets:** `home_widget`, Swift (WidgetKit), Kotlin (Android AppWidget)

## Project Layout

```text
lib/
├── main.dart                     # App bootstrap, App Group binding, notification setup
├── models/lesson.dart            # Lesson data model
├── screens/                      # Login, Home (schedule view), Settings
├── services/
│   ├── schedule_api.dart         # Authenticated HTTP client with cookie jar
│   ├── schedule_parser.dart      # HTML timetable parser
│   ├── schedule_repository.dart  # Cache-first fetch & persistence layer
│   ├── schedule_diff.dart        # Change detection between schedule snapshots
│   ├── background.dart           # Periodic background sync handler
│   ├── notifications.dart        # Local lesson & change notifications
│   ├── widget_sync.dart          # Pushes timeline payload to iOS/Android widgets
│   ├── week_parity.dart          # Odd/even academic week calculation
│   └── secure_store.dart         # Encrypted credential storage
├── state/app_state.dart          # ChangeNotifier state container
└── widgets/                      # Lesson tiles and UI primitives
ios/ScheduleWidget/               # Native Swift WidgetKit extension
android/.../ZtuWidgetProvider.kt  # Native Android AppWidget provider
.github/workflows/                # Unsigned .ipa cloud build pipeline
```

## Local Setup

Requirements: Flutter SDK (Dart `>=3.11.5`), Android Studio / Xcode for device builds.

```bash
flutter pub get
flutter run
```

To run tests and static analysis:

```bash
flutter analyze
flutter test
```

For iOS widget setup and unsigned `.ipa` CI builds, see [IOS_DEPLOY.md](IOS_DEPLOY.md).

## License

[MIT](LICENSE)
