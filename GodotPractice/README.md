# Godot 4.5 .NET — дни 1 и 2

Два последовательных учебных проекта с оригинальными SVG-ресурсами.

| День | Проект | Содержание |
|---|---|---|
| 1 | [Crystal Scout](Day01/) | Area2D, AnimatedSprite2D, C#, жизненный цикл, Input Map и экспорт |
| 2 | [Crystal Vault](Day02/) | Физика, подземелье, TileMapLayer, сигналы, враги, HUD, GameState и пул |

## Запуск

1. Установить [Godot 4.5 .NET](https://godotengine.org/download/archive/4.5-stable/) и [.NET SDK 8](https://dotnet.microsoft.com/download/dotnet/8.0).
2. В Godot Project Manager открыть `Day01/project.godot` или `Day02/project.godot`.
3. Дождаться импорта ресурсов и нажать Build, затем F5.

Исходники и конфигурации экспорта хранятся в Git. Папки `.godot/` и `build/` исключены: редактор и экспортёр создают их автоматически.

Требования: [День 1](https://yaroslavrychikin-crypto.github.io/Practika-3k/day-01.html), [День 2](https://yaroslavrychikin-crypto.github.io/Practika-3k/day-02.html).

Ограничение: Godot 4.5 .NET не экспортирует C#-проекты в Web согласно [официальной документации](https://docs.godotengine.org/en/4.5/tutorials/scripting/c_sharp/index.html). Поэтому публикация Web-билда на itch.io не выполнялась. Не подменяли C# другим языком для основного проекта.
