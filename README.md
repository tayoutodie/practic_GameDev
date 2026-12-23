# Учебная практика по разработке игр — 8 дней

Результаты практики по [учебной программе Game Dev](https://yaroslavrychikin-crypto.github.io/Practika-3k/). В репозитории четыре учебных стека: Godot .NET/C#, Unreal Engine/Paper2D/C++, LibGDX/Kotlin и Roblox Studio/Luau. День 8 посвящён игровому дизайну, математике, паттернам и измерению производительности.

## Содержание по дням

| День | Движок | Выполненная работа | Описание и запуск |
|---|---|---|---|
| 1 | Godot .NET + C# | Crystal Scout: сцена, спрайты, движение, анимация, Input Map, экспорт | [README дня 1](GodotPractice/Day01/README.md) |
| 2 | Godot .NET + C# | Crystal Vault: TileMap, физика, враги, предметы, HUD, меню, состояния игры, пул | [README дня 2](GodotPractice/Day02/README.md) |
| 3 | Unreal Engine + C++ | Lantern Run: Paper2D, ортографическая камера, движение и прыжок, фонари, противники | [README дня 3](UnrealPractice/README_DAY03.md) |
| 4 | Unreal Engine + C++ | Lantern Run: UMG, здоровье, атака, анимации, звук, пул предметов, подготовка эффектов и упаковки | [README дня 4](UnrealPractice/README_DAY04.md) |
| 5 | LibGDX + Kotlin | CoinQuest: Box2D, вертикальный платформер, монеты, HUD, звук, JAR и автономная сборка | [README дня 5](LibGDXPractice/README.md) |
| 6 | Roblox Studio + Luau | RobloxQuest-Day6: 3D-уровень, сервер и клиенты, RemoteEvent, смена цвета объектов | [README дня 6](RobloxPractice/README_DAY06.md) |
| 7 | Roblox Studio + Luau | RobloxQuest-Day7: монеты, счётчик, таймер, HUD, магазин, NPC, DataStore | [README дня 7](RobloxPractice/README_DAY07.md) |
| 8 | Godot + GDScript | Signal Runner: дизайн, баланс, векторы, интерполяция, State, Observer, Object Pool, замеры | [README дня 8](Day08Design/README.md) |

## Как открыть проекты

- Godot: открыть нужный `project.godot` в папке дня и нажать F5. Для дней 1–2 потребуется редакция .NET и .NET SDK 8; день 8 использует GDScript.
- Unreal: открыть `UnrealPractice/PaperPractice.uproject`, собрать модуль, импортировать оригинальные спрайты и звуки одним скриптом, затем нажать Play. Дни 3–4 продолжают один проект; готовая сцена генерируется при запуске. [Точная инструкция](UnrealPractice/README.md).
- LibGDX: открыть `LibGDXPractice` в IntelliJ IDEA с JDK 17 и выполнить задачу Gradle `lwjgl3:run`.
- Roblox: выбрать File → Open from File и открыть `RobloxPractice/RobloxQuest-Day6.rbxl` либо `RobloxQuest-Day7.rbxl`.

## Проверка

Дни 1, 2, 5 и 8 прошли автоматические и графические проверки в Linux; для Godot .NET также экспортированы Windows-сборки, но независимый запуск этих сборок на Windows не проверялся. По сообщению владельца репозитория все восемь проектов работают после локальной проверки; в Unreal отдельно исправлены камера, отображение и HUD и импортированы спрайты; в Roblox подтверждены запуск двух игроков, монеты, счётчик и реакция NPC. Подробные результаты и отдельные непроверенные пункты описаны в README и TESTING проектов.

В Git включены исходники, оригинальные ресурсы, проектные файлы, документация и полученные в реальных запусках кадры/видео. Кэши, временные файлы и крупные каталоги сборок исключены. Unreal-ассеты, которые создаются редактором из исходного атласа, воспроизводятся скриптом импорта; бинарные файлы с локального компьютера в эту копию не передавались.
