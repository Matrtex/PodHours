<div align="center">
  <img src="../images/logo-squircle.png" width="108" height="108" alt="Значок приложения PodHours / PodsStats">

  <h1>PodHours / PodsStats</h1>
  <h3>Каждый час в наушниках — как на ладони.</h3>
  <p>Локальный разбор выгрузок Apple Здоровья и аудиоданных устройства: динамика прослушивания, привычки по дням, характеристики моделей и безопасная громкость.</p>

  <p>
    <a href="../BUILD.en.md"><img alt="Все платформы" src="https://img.shields.io/badge/Платформы-Apple_·_Android_·_Desktop_·_Web-34424F?style=flat-square"></a>
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/Matrtex/PodHours?style=flat-square&amp;color=27796C"></a>
    <a href="https://github.com/Matrtex/PodHours/actions/workflows/check.yml"><img alt="Check Status" src="https://img.shields.io/github/actions/workflow/status/Matrtex/PodHours/check.yml?branch=main&amp;style=flat-square&amp;label=Check"></a>
    <a href="../../LICENSE"><img alt="Некоммерческая лицензия" src="https://img.shields.io/badge/Лицензия-Только_некоммерческое_использование-B45309?style=flat-square"></a>
  </p>

  <p>
    <a href="../../README.md">简体中文</a> ·
    <a href="README.zh-TW.md">繁體中文</a> ·
    <a href="README.en.md">English</a> ·
    <a href="README.ja.md">日本語</a> ·
    <a href="README.ko.md">한국어</a> ·
    <a href="README.fr.md">Français</a> ·
    <a href="README.de.md">Deutsch</a> ·
    <a href="README.es.md">Español</a> ·
    <a href="README.pt-BR.md">Português (Brasil)</a> ·
    <strong>Русский</strong> ·
    <a href="README.ar.md">العربية</a>
  </p>

  <p>
    <a href="https://podhours.daipai.dev/"><strong>Открыть веб-версию</strong></a> ·
    <a href="https://matrtex.github.io/PodHours-PodsStats/"><strong>GitHub Pages</strong></a> ·
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><strong>Скачать</strong></a> ·
    <a href="#preview">Скриншоты</a> ·
    <a href="#getting-started">Начало работы</a> ·
    <a href="#local-dev">Локальный запуск</a>
  </p>

  <br>

  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/workbench-hero-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/workbench-hero-light.png"><img src="../images/screenshots/web/workbench-hero-light.png" width="90%" alt="Рабочее пространство веб- и десктоп-версии PodHours"></picture>
  <p><sub>Реальный интерфейс веб-версии и клиента (одинаковый для Windows / Linux) · Исходные данные Здоровья обрабатываются на 100 % локально</sub></p>
</div>

---

<h2 id="preview">Перетащите архив Здоровья — отчёт готов за пару секунд</h2>

Выгрузите `export.zip` или `export.xml` из приложения «Здоровье» на iPhone и перетащите файл в окно: вы сразу увидите общее время, кривую по дням, тепловой календарь и недавние сессии. Нет файла под рукой? Запустите **демо-отчёт за 180 дней** в один клик.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-overview-light.png"><img src="../images/screenshots/web/report-overview-light.png" width="48%" alt="Сводный отчёт, тренды и тепловой календарь PodHours"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-fun-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-fun-light.png"><img src="../images/screenshots/web/report-fun-light.png" width="48%" alt="Машина времени прослушивания, 12 достижений и дуэль наушников"></picture>
  <p><sub>Слева: Сводка, графики и календарь (Полярный белый) · Справа: Машина времени, значки и сравнение наушников (Полуночное море)</sub></p>
</div>

## Тринадцать тем Liquid Glass, постеры и добровольный рейтинг

Переключайтесь между системной темой и 12 светлыми/тёмными темами в стиле Apple Liquid Glass с опциональным снегопадом, сугробами и ледяной кромкой. Сохраняйте постеры со своим профилем прослушивания в разных форматах или присоединяйтесь по никнейму к еженедельному, месячному и годовому рейтингам.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/poster-share-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/poster-share-light.png"><img src="../images/screenshots/web/poster-share-light.png" width="48%" alt="Окно создания постера профиля прослушивания в разных форматах"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/leaderboard-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/leaderboard-light.png"><img src="../images/screenshots/web/leaderboard-light.png" width="48%" alt="Публичный рейтинг PodHours за неделю, месяц и год"></picture>
  <p><sub>Слева: Постер профиля прослушивания (Сумеречный индиго) · Справа: Публичный рейтинг (Лесной мох)</sub></p>
</div>

## Каталог из 1 777 устройств и встроенная аудиолаборатория

В базе собраны **1 777 проводных, беспроводных и других аудиоустройств в 19 категориях**, включая **53 вырезанных фото**, **110 подробных описаний** и **39 карточек серий**, а также личную полку наушников. Во вкладке инструментов доступны слепой тест 360° пространственного звука, проверка порога высоких частот, посадка амбушюр и микшер зимних звуков на Web Audio.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-grid-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-grid-light.png"><img src="../images/screenshots/web/catalog-grid-light.png" width="48%" alt="Каталог из 1 777 аудиоустройств PodHours"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-detail-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-detail-light.png"><img src="../images/screenshots/web/catalog-detail-light.png" width="48%" alt="Карточка устройства и акустические параметры Sony WH-1000XM6"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-lab-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-lab-light.png"><img src="../images/screenshots/web/tools-lab-light.png" width="48%" alt="Микшер белого шума и зимней атмосферы Web Audio"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-spatial-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-spatial-light.png"><img src="../images/screenshots/web/tools-spatial-light.png" width="48%" alt="Радар слепого теста пространственного звука 360°"></picture>
  <p><sub>Сверху: Каталог моделей (Ледяная глазурь) и карточка характеристик · Снизу: Зимний микшер (Ледяной синий) и радар 360° (Янтарный закат)</sub></p>
</div>

## Нативное приложение для iPhone (PodsStats · iOS 26 Liquid Glass)

Нативный клиент на SwiftUI объединяет вкладки **Сегодня, Статистика, Устройства и Профиль**, включая **матричные LED-часы**, праздничные темы с ёлкой, парящую панель **iOS 26 Liquid Glass**, неоновые графики, **сцену устройств с кольцом частиц** и настройку частоты до 120 Гц.

<div align="center">
  <a href="../images/screenshots/ios/ios-today-christmas.png"><img src="../images/screenshots/ios/ios-today-christmas.png" width="23%" alt="PodsStats iPhone вкладка Сегодня"></a>
  &nbsp;
  <a href="../images/screenshots/ios/ios-stats-christmas.png"><img src="../images/screenshots/ios/ios-stats-christmas.png" width="23%" alt="PodsStats iPhone вкладка Статистика"></a>
  &nbsp;
  <a href="../images/screenshots/ios/ios-devices-aurora.png"><img src="../images/screenshots/ios/ios-devices-aurora.png" width="23%" alt="PodsStats iPhone сцена устройств"></a>
  &nbsp;
  <a href="../images/screenshots/ios/ios-profile-frost.png"><img src="../images/screenshots/ios/ios-profile-frost.png" width="23%" alt="PodsStats iPhone профиль"></a>
  <p><sub>Слева направо: Сегодня (Рождество · ёлка и LED-часы) · Отчёты · Сцена устройств (Аврора) · Профиль (Ледяной синий)</sub></p>
</div>

> **Примечание о скриншотах**: веб- и десктоп-изображения сняты с реального интерфейса в корпусе **MacBook Pro OLED 2026 (серебристо-белый в светлой теме / серый космос в темной · вырез Dynamic Island)**; нативные скриншоты iOS получены напрямую из SwiftUI-приложения `PodsStats` в симуляторе Xcode iOS 26 в корпусе **iPhone 18 Pro Max (ледниковый синий в светлой теме / серый космос в темной)**. Платформы без собственных скриншотов (Wear OS, HarmonyOS) не подменяются другими.

---

<h2 id="getting-started">Выберите удобный способ запуска</h2>

- **Прямо в браузере**: откройте [https://podhours.daipai.dev/](https://podhours.daipai.dev/). В приложении «Здоровье» на iPhone нажмите на аватар профиля справа сверху → **Экспортировать все медданные** и перетащите `export.zip` или `export.xml`.
- **Установить приложение**: скачайте сборки с [GitHub Releases](https://github.com/Matrtex/PodHours/releases/latest) (подробности о подписи см. в [BUILD.md](../BUILD.en.md)):

| Платформа | Пакет / Вход | Источник данных и особенности |
| --- | --- | --- |
| **iPhone / iPad** | Release `.ipa` или сборка из исходников | Прямое чтение HealthKit «Уровень звука наушников» + виджеты (в Release ad-hoc-подпись, нужна переподпись для HealthKit) |
| **Apple Watch** | В комплекте с iOS-сборкой | Автосинхронизация сводок за сегодня и 7 дней + расширения циферблата |
| **Mac** | `.dmg` `macos-arm64` / `macos-x86_64` | Нативное окно SwiftUI (ad-hoc-подпись); разбор выгрузок Здоровья и локальные сводки LLM |
| **visionOS** | Сборка из исходников | Нативное пространственное окно |
| **Windows** | `-installer.exe` / `-portable.exe` | Приложение Electron с локальным разбором файлов, определением аудиовыходов и всей лабораторией |
| **Linux** | `-linux-x86_64-portable.AppImage` | Портативный образ AppImage без установки |
| **Android / Wear OS** | `-universal-release.apk` (`android` / `wearos`) | Смартфон разбирает экспорты и ведёт таймер воспроизведения; часы получают синхронизированную сводку |

<details>
  <summary>Уникальные возможности нативного приложения Apple (PodsStats) и руководство</summary>

- **Нативный интерфейс Apple**: четыре вкладки SwiftUI («Сегодня», «Статистика», «Устройства», «Профиль») с LED-часами, 24-часовым радаром, сценой с частицами, связкой с шагами, сном, тренировками и пульсом, итогом года и **локальной обрезкой фото устройств через Apple Vision**.
- **Энергосбережение и отладка**: режим снижения нагрузки «Минимальные эффекты», встроенный журнал диагностики, резервное копирование настроек в iCloud Drive и блокировка приложения.
- **Подробная справка**: см. [USAGE.md](../USAGE.en.md) — описание всех кнопок, формул и решений частых проблем.

</details>

<h2 id="local-dev">Локальный запуск и структура репозитория</h2>

| Путь | Назначение |
| --- | --- |
| `PodsStats/`, `PodsStatsWidgets/`, `PodsStatsWatch/` | Приложение iPhone / iPad, виджеты и компаньон Apple Watch (SwiftUI) |
| `PodsStatsPlatform/` | Нативные окна для macOS и visionOS |
| `Shared/` | Общие компоненты Apple: Liquid Glass, зимние эффекты, каталог, блокировка и движок статистики |
| `server/web/` | Веб-интерфейс, ресурсы каталога и инструменты (разбор архивов идёт полностью в Web Worker) |
| `server/leaderboard.py` | Лёгкий Python WSGI-сервер для раздачи статики и публичного рейтинга на SQLite |
| `desktop/`, `android/` | Обёртки Electron (Windows / Linux) и нативные проекты Android / Wear OS |
| `tools/`, `.github/workflows/` | Генерация Xcode-проекта, проверка версий, авторелизы и очистка артефактов CI |

```bash
# 1. Запустить локальный веб-предпросмотр (http://127.0.0.1:8765)
python -c "from pathlib import Path; from tempfile import TemporaryDirectory; from wsgiref.simple_server import make_server; from server import leaderboard; tmp = TemporaryDirectory(prefix='podhours-'); leaderboard.DATABASE = Path(tmp.name) / 'leaderboard.sqlite3'; leaderboard.initialize(); make_server('127.0.0.1', 8765, leaderboard.application).serve_forever()"

# 2. Проверить синхронизацию версий, синтаксис JS/Python и ресурсы каталога
python tools/check_repo.py

# 3. Сгенерировать и открыть Xcode-проект на macOS
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

Документация: [Руководство пользователя](../USAGE.en.md) · [Сборка и подпись](../BUILD.en.md) · [Развёртывание сервера](../DEPLOYMENT.en.md) · [Список изменений](../../RELEASE_NOTES.md) · [План развития](../../TODO.md) · [Безопасность](../../SECURITY.md)

## Благодарности и лицензия

| Проект / Компонент | Роль | Условия и лицензия |
| --- | --- | --- |
| [erdong97/podhours-local](https://github.com/erdong97/podhours-local) | Исходный проект | Репозиторий переработан и расширен на все платформы на его основе |
| [@zip.js/zip.js](https://github.com/gildas-lormeau/zip.js) / [saxes](https://github.com/lddubeau/saxes) / `xmlchars` | Распаковка ZIP и потоковый разбор XML в браузере | См. [NOTICE](../../server/web/vendor/NOTICE) |
| `ZIPFoundation` / `llama.cpp` | Распаковка архивов и локальный инференс на устройствах Apple | См. [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) |
| `Electron` / `AndroidX` / [Lucide](https://lucide.dev/) | Кроссплатформенная оболочка и иконки интерфейса | См. [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) |

Оригинальный код и доработки этого репозитория распространяются по [Некоммерческой лицензии](../../LICENSE) (**любое коммерческое использование строго запрещено**; только для личного изучения и некоммерческого применения). Товарные знаки и справочные изображения устройств принадлежат их правообладателям; статистика носит информационный характер и не заменяет медицинскую консультацию.

---

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date" alt="График звёзд Matrtex/PodHours">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/Matrtex/PodHours/graphs/contributors">
    <img src="https://contrib.rocks/image?repo=Matrtex/PodHours" alt="Участники PodHours">
  </a>
</p>
