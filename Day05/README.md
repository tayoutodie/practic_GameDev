# День 5. CoinQuest: Clockwork Caverns

Учебный 2D-платформер на LibGDX 1.14.2, Kotlin/JVM и Box2D. Цель: собрать восемь золотых монет в пещере, перепрыгивая с платформы на платформу и избегая механических стражей. Это отдельный Gradle-проект с модулями `core` и `lwjgl3`, совместимый с IntelliJ IDEA.

[Задание пятого дня](https://yaroslavrychikin-crypto.github.io/Practika-3k/day-05.html)

![Игровой кадр: первая монета собрана, виден HUD и враг](../LibGDXPractice/docs/gameplay.png)

## Что реализовано

| Тема программы | Реализация |
|---|---|
| JDK/Gradle/IntelliJ | Gradle Wrapper 8.12, Kotlin 2.1.20, два модуля, JVM target 17 |
| Kotlin | `data class RunStats`, `sealed interface GameState`, nullable ссылки на аудио |
| Lifecycle | `CoinQuest.create/render/resize/dispose`, аккуратное управление ресурсами |
| Отрисовка | SpriteBatch, FitViewport, OrthographicCamera, единый TextureAtlas, анимация idle/run/jump |
| Ассеты | Оригинальный пиксель-арт и синтезированные WAV; TexturePacker, AssetManager, Nearest |
| Box2D | DynamicBody игрока, StaticBody платформ и монет, KinematicBody врагов, сенсоры, контакты, фиксированный шаг 1/60 |
| UI | Scene2D Stage, Table, Skin, ProgressBar, Label, TextButton, InputMultiplexer |
| Игровой цикл | 8 монет, 3 HP, патрули, временная неуязвимость, состояния Playing/Paused/Won/Lost |
| Домашнее задание | Вертикальный участок, камера следует по X и Y; меню паузы; звуки монеты, прыжка, урона и фоновая мелодия; упаковка JAR/Construo |
| Паттерны | State, Observer-подобный callback для статистики, Object Pool из 96 частиц |

![Настоящий игровой кадр с меню паузы](../LibGDXPractice/docs/pause.png)

## Архитектура

- `core/.../CoinQuest.kt` — жизненный цикл, ввод, камера, кадр.
- `core/.../Level.kt` — мир Box2D, платформы, сенсоры, обработка монет после physics step, враги и пул частиц.
- `core/.../Model.kt` — правила, параметры и закрытый набор состояний.
- `core/.../Assets.kt` — AssetManager, атлас и звуки; освобождает ресурсы.
- `core/.../Hud.kt` — UI и меню, обновляет HP/счёт только при событиях.
- `lwjgl3/.../Lwjgl3Launcher.kt` — desktop entry point.
- `art/`, `assets/`, `tools/generate_art.py` — исходная и упакованная графика, исходный генератор графики и звука; PNG переупакованы штатным TexturePacker.

## Фактический результат проверок

- Kotlin-код успешно скомпилирован (Gradle и независимая проверка компилятором).
- В Linux через виртуальный дисплей X11 с программным OpenGL открыт реальный экран игры и успешно выполнены проверки движения, датчика монеты, паузы и прыжка. Скриншоты выше получены из игрового framebuffer, а не являются макетами.
- При этой проверке измерен 1 вызов отрисовки SpriteBatch для игрового мира; HUD рисуется отдельным Stage. Аудио в дымовом тесте отключено; ручное прослушивание и запуск на другой физической машине не проверены.

- С помощью реального игрового рендерера и автоматизированного маршрута `--demo` собраны **8/8 монет**, получены два удара от стражей (1 HP осталось), показано окно победы. Маршрут использует только движение и прыжок; счёт и физика не подменяются.
- Штатный TexturePacker успешно перепаковал авторские PNG в атлас.
- Под JDK 17 выполнены `lwjgl3:jar` и `lwjgl3:packageLinuxX64`. Созданы fat JAR (17 МБ) и Linux ZIP Construo (42 МБ).
- Запуск `java -jar ... --smoke` под JDK 17 и запуск распакованного `CoinQuest --smoke` с удалённым JAVA_HOME и пустым PATH успешно завершили реальные проверки. Второй запуск использовал встроенную JVM.
- Windows x64 target настроен, но Windows-исполняемый файл на Windows не запускался. Для этого нужна отдельная Windows-машина; такой результат не заявляется.

![Настоящий кадр завершённого маршрута: 8/8 монет](../LibGDXPractice/docs/victory.png)

## Контрольные суммы созданных сборок

```text
23e90d05835f71a98814d65282c342a884e36e743021a17062ce2e15f669271b  lwjgl3/build/libs/CoinQuest-1.0.0.jar
2637f29c77a196ff18e506d61fa3859c9e94697652a3da1025253f781c42048c  lwjgl3/build/construo/dist/CoinQuest-linuxX64.zip
```

[Видео автоматического прохождения и экрана победы (30 секунд; MP4)](../LibGDXPractice/docs/demo.mp4). Записано с настоящего окна игры.

**Исходные файлы проекта:** [папка проекта](../LibGDXPractice/). · [Все дни](../README.md).
