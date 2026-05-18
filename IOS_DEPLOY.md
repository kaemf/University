# iOS деплой — хендофф

Цель: собрать приложение **University** с домашним виджетом на iPhone так,
чтобы подпись **сама переподписывалась каждые 7 дней без ноутбука**
(бесплатный Apple ID + SideStore).

Стратегия: **облачная сборка unsigned `.ipa` (GitHub Actions) → SideStore
на iPhone подписывает его твоим Apple ID и сам переподписывает по Wi-Fi.**
Полный Xcode на этом Mac не нужен (стоит только Command Line Tools).

---

## Идентификаторы (не менять — зашиты в коде и entitlements)

| Что | Значение |
|---|---|
| App bundle id | `ua.edu.ztu.ztuschedule` |
| Widget bundle id | `ua.edu.ztu.ztuschedule.ScheduleWidget` |
| App Group | `group.ua.edu.ztu.ztuschedule` |
| GitHub repo | `github.com/kaemf/University` |

App Group захардкожен в `lib/main.dart`
(`HomeWidget.setAppGroupId`) и в `ios/ScheduleWidget/ScheduleWidget.swift`.

---

## Что уже сделано в репозитории

- В `ios/Runner.xcodeproj` добавлен таргет **ScheduleWidget**
  (WidgetKit app-extension, iOS 14+), исходник —
  `ios/ScheduleWidget/ScheduleWidget.swift`.
- `.appex` встроен в Runner (фаза *Embed App Extensions*), Runner зависит
  от виджета.
- App Group entitlements на обоих таргетах:
  `ios/Runner/Runner.entitlements`,
  `ios/ScheduleWidget/ScheduleWidget.entitlements`.
- `ios/ScheduleWidget/Info.plist` — Info.plist расширения.
- `.github/workflows/ios-unsigned-ipa.yml` — облачная сборка unsigned `.ipa`.
- `ios/scripts/add_widget_target.rb` — идемпотентный скрипт, который
  пересоздаёт таргет виджета, если проект Xcode будет перегенерён
  (`cd ios && ruby scripts/add_widget_target.rb`, нужен gem `xcodeproj`).

Flutter-сторона (home_widget / workmanager / shared_preferences) уже была
настроена ранее — не трогать.

---

## Шаг 1. Получить `.ipa` из облака

1. Запушить ветку/тег в GitHub (workflow стоит на push в `master`, на теги
   `v*` и на ручной запуск).
2. GitHub → вкладка **Actions** → workflow **iOS unsigned IPA** → дождаться
   зелёного билда.
3. Скачать артефакт **University-unsigned-ipa** (или, если пушнут тег
   `vX.Y.Z`, скачать `.ipa` из созданного **Release** — у него стабильный
   URL, удобно для SideStore).
4. В логах шага *Package into .ipa* проверить строку
   `Embedded extensions:` — там должен быть `ScheduleWidget.appex`.
   Если `(none — widget not embedded!)` — сборка виджета сломалась, чинить
   до раздачи на телефон.

`.ipa` намеренно **без подписи** — её поставит SideStore на устройстве.

## Шаг 2. Один раз поднять SideStore на iPhone (нужен этот Mac однократно)

Это единственный момент, где нужен компьютер. Дальше — никогда.

1. На Mac установить AltServer (altstore.io) + iTunes/Apple Devices для
   служб; подключить iPhone кабелем, разблокировать, «Доверять».
2. Через AltServer сделать **Install AltStore/SideStore** → на телефон
   ставится `SideStore.ipa`.
3. Из App Store на iPhone поставить бесплатное приложение **WireGuard**.
4. Сгенерировать **pairing file** и `SideStore.conf` (инструкция в
   `wiki.sidestore.io`), импортировать `SideStore.conf` в WireGuard как
   туннель и **включить туннель (Always-on)**.
5. Открыть SideStore → войти своим **бесплатным Apple ID** (это и есть
   подпись; пароль вводится только в приложении на телефоне).

> **Только ты (GUI/устройство, Claude не может):** ввод Apple ID, кабельное
> подключение и разблокировка телефона, «Доверять разработчику» в
> *Настройки → Основные → VPN и управление устройством*.

## Шаг 3. Поставить приложение

1. В SideStore → **+** → выбрать скачанный `University-unsigned.ipa`
   (через Files / по URL релиза).
2. SideStore подпишет его твоим Apple ID и установит. На устройстве
   подтвердить доверие разработчику (см. выше).
3. Добавить виджет: долгий тап на домашнем экране → **+** → «Розклад».

## Шаг 4. Авто-переподпись каждые 7 дней БЕЗ ноутбука

Это и есть то, ради чего всё затевалось:

- Туннель **WireGuard всегда включён** → SideStore в фоне сам
  переподписывает приложение по Wi-Fi/интернету твоим Apple ID до того,
  как истекут 7 дней. Ноутбук **не нужен**.
- iOS не гарантирует 100% фоновых запусков. Подстраховка без компьютера:
  раз в несколько дней открыть SideStore и тапнуть **Refresh All**
  (10 секунд, телефон сам). Зарядка + Wi-Fi повышают надёжность фона.

---

## Грабли (важно)

- **Бесплатный Apple ID = лимиты.** Сертификат живёт 7 дней (решается
  SideStore). Лимит ~3 App ID за 7 дней; приложение + виджет = 2 App ID —
  в лимит укладываемся, но не ставь рядом много других сайдлоад-приложений.
- **App Group и free-аккаунт.** На бесплатном аккаунте кастомную App Group
  нельзя зарегистрировать в портале Apple — SideStore/AltStore сами
  переписывают идентификатор группы и bundle id согласованно для Runner и
  виджета. Если виджет показывает «Немає пар», хотя в приложении расписание
  есть — это рассинхрон App Group: переустановить через SideStore так,
  чтобы и приложение, и виджет были подписаны **одним** заходом (один
  `.ipa`, что у нас и есть — виджет встроен внутрь).
- **Версии.** В `ios/ScheduleWidget/Info.plist` версия берётся из
  `MARKETING_VERSION`/`CURRENT_PROJECT_VERSION` таргета виджета (сейчас
  `1.0.0` / `1`). iOS требует совпадения версии расширения с приложением.
  При смене `version:` в `pubspec.yaml` — обнови эти два значения в
  `ios/scripts/add_widget_target.rb` и перегенери, либо правь прямо в
  build settings таргета.
- **Перегенерация iOS-проекта.** Если кто-то снесёт `ios/` и сделает
  `flutter create .` — таргет виджета пропадёт. Восстановление:
  `cd ios && ruby scripts/add_widget_target.rb` (поставить gem:
  `gem install --user-install xcodeproj`).
- **Xcode на этом Mac.** Полного `Xcode.app` нет и не требуется — сборка
  только в облаке. Не пытаться `flutter build ios` локально.

---

## Если продолжает Claude на этом Mac

Скажи: «продолжи iOS-деплой по IOS_DEPLOY.md». Контекст: всё из раздела
«Что уже сделано» закоммичено; дальше — Шаги 1–4 (часть требует твоих
действий с Apple ID/устройством, это помечено).

Источники по SideStore:
- [SideStore Docs — FAQ](https://wiki.sidestore.io/faq/)
- [SideStore Docs — Common Issues](https://docs.sidestore.io/docs/troubleshooting/common-issues)
- [SideStore install instructions](https://github.com/asdfzxcvbn/instructions/blob/main/install-sidestore.md)
