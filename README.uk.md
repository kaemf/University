[English](README.md) | **Українська** | [Русский](README.ru.md)

# University (ZTU Schedule)

Кросплатформний мобільний застосунок на Flutter для перегляду розкладу Житомирської політехніки (ЖТУ) з нативними віджетами домашнього екрана під iOS (WidgetKit) та Android (AppWidget).

## Можливості

- **Авторизація та парсинг порталу:** вхід із збереженням cookies (`dio` + `cookie_jar`) та розбір HTML-сторінок розкладу (`html`) у типізовану модель `Lesson`.
- **Офлайн-кеш:** збереження облікових даних у захищеному сховищі ОС (`flutter_secure_storage`) та локальний кеш розкладу (`shared_preferences`) із розрахунком парності тижнів (`week_parity.dart`).
- **Фонова синхронізація та сповіщення:** періодичне оновлення через `workmanager`, порівняння знімків розкладу (`schedule_diff.dart`) і локальні пуші (`flutter_local_notifications`).
- **Нативні віджети:** передача даних із Flutter у нативні розширення через `home_widget`:
  - **iOS:** розширення WidgetKit на Swift (`ios/ScheduleWidget/ScheduleWidget.swift`) з App Group `group.ua.edu.ztu.ztuschedule`.
  - **Android:** `ZtuWidgetProvider.kt` на Kotlin.
- **Хмарна збірка iOS:** workflow [`.github/workflows/ios-unsigned-ipa.yml`](.github/workflows/ios-unsigned-ipa.yml) збирає непідписаний `.ipa` для підпису через SideStore (деталі в [IOS_DEPLOY.md](IOS_DEPLOY.md)).

## Запуск

```bash
flutter pub get
flutter run
```

Аналіз коду й тести:

```bash
flutter analyze
flutter test
```

## Ліцензія

[MIT](LICENSE)
