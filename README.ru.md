[English](README.md) | [Українська](README.uk.md) | **Русский**

# University (ZTU Schedule)

Кроссплатформенное мобильное приложение на Flutter для просмотра расписания Житомирской политехники (ЖТУ) с нативными виджетами домашнего экрана для iOS (WidgetKit) и Android (AppWidget).

## Возможности

- **Авторизация и парсинг портала:** вход с сохранением cookies (`dio` + `cookie_jar`) и разбор HTML-страниц расписания (`html`) в типизированную модель `Lesson`.
- **Офлайн-кеш:** хранение учётных данных в защищённом хранилище ОС (`flutter_secure_storage`) и локальный кеш расписания (`shared_preferences`) с расчётом чётности недель (`week_parity.dart`).
- **Фоновая синхронизация и уведомления:** периодическое обновление через `workmanager`, сравнение снимков расписания (`schedule_diff.dart`) и локальные уведомления (`flutter_local_notifications`).
- **Нативные виджеты:** передача данных из Flutter в нативные расширения через `home_widget`:
  - **iOS:** расширение WidgetKit на Swift (`ios/ScheduleWidget/ScheduleWidget.swift`) с App Group `group.ua.edu.ztu.ztuschedule`.
  - **Android:** `ZtuWidgetProvider.kt` на Kotlin.
- **Облачная сборка iOS:** workflow [`.github/workflows/ios-unsigned-ipa.yml`](.github/workflows/ios-unsigned-ipa.yml) собирает неподписанный `.ipa` для подписи через SideStore (подробности в [IOS_DEPLOY.md](IOS_DEPLOY.md)).

## Запуск

```bash
flutter pub get
flutter run
```

Анализ кода и тесты:

```bash
flutter analyze
flutter test
```

## Лицензия

[MIT](LICENSE)
