# День 1 — Crystal Scout

Учебный прототип движения персонажа на Godot 4.5 .NET и C#.

## Выполнение задания

- Портретное разрешение 480×720, режим масштабирования canvas_items и aspect keep, Compatibility.
- Сцена `Scenes/player.tscn`: Area2D, AnimatedSprite2D с walk/up/idle, коллизионная капсула CollisionShape2D.
- C#-скрипт `Scripts/Player.cs`: partial, override, [Export] Speed, _Ready, _Process, сигнал Hit, обработка BodyEntered, безопасное отключение формы через SetDeferred.
- WASD и стрелки привязаны к Input Map, Input.GetVector нормализует диагональ, Position ограничена границами окна.
- `Main.tscn`: препятствие StaticBody2D и индикатор сигнала, перезапуск после столкновения.
- Оригинальные SVG-спрайты и кадры анимации в `Art/`.
- Настроены профили экспорта Windows x86-64 и Linux x86-64.

## Как работает

WASD / стрелки управляют движением. При столкновении с ящиком персонаж исчезает и индикатор меняется по сигналу Hit. Клавиша R возвращает игрока.

## Проверка

Использовались Godot 4.5.stable.mono и .NET SDK 8.0.428. Сборка C# завершилась без предупреждений и ошибок. Функциональный тест `Tests/smoke.gd` проверяет семь утверждений: перемещение, нормализацию диагонали, idle и up, столкновение, сигнал Hit и рестарт. Все семь проверок прошли. Выполнена Linux release-сборка и её запуск в режиме headless. Windows x64 release экспортирован, но не запускался на Windows.

[Лог функциональной проверки](../GodotPractice/Day01/Evidence/smoke.txt).

Web-экспорт C# в Godot 4.5 не поддерживается ([официальное ограничение](https://docs.godotengine.org/en/4.5/tutorials/scripting/c_sharp/index.html)), поэтому домашнее задание с itch.io не выполнено.

[Задание](https://yaroslavrychikin-crypto.github.io/Practika-3k/day-01.html).

![Реальный запуск игры](../GodotPractice/Day01/Evidence/game.png)

**Исходные файлы проекта:** [папка проекта](../GodotPractice/Day01/). · [Все дни](../README.md).
