# День 2 — Crystal Vault

2D-подземелье с игровым циклом: собрать восемь монет, избегать ловушек и стражей, использовать бонусы и добраться до экрана победы. Если HP закончится, отображается результат и предлагается рестарт.

## Управление

| Действие | Клавиши |
|---|---|
| Движение | WASD / стрелки |
| Магический импульс | Пробел |
| Пауза/продолжение | Esc / кнопка в HUD |
| Повтор | Кнопка «Ещё раз» на экране результата |

На сенсорном экране предусмотрены TouchScreenButton (направления и импульс).

## Что реализовано

| Требование | Файл / реализация |
|---|---|
| Физические слои | `project.godot`: walls=1, player=2, enemies=4, coins=8; маска игрока 5 |
| TileSet с Physics Layer 0 и TileMapLayer | `Main.cs`: отдельные слои пола и стен, полноразмерные коллизии стен |
| StaticBody2D | Сундук с Sprite2D и CollisionShape2D |
| RigidBody2D | Ящик передвигается импульсом при физическом контакте |
| CharacterBody2D | Игрок, страж и патруль; MoveAndSlide при движении игрока |
| Area2D и BodyEntered | Ловушки, монеты и предметы, AttackZone у обоих врагов |
| Здоровье и щит | `Player.cs`: здоровье, щит, неуязвимость через Timer, StatsChanged, Died |
| Враги | `EnemyStanding.cs`, `EnemyPatrol.cs`: страж с зоной атаки и патруль Path2D/PathFollow2D, движение туда-обратно, урон 10 |
| Ловушки | `Trap.cs`: шипы с уроном 20, одноразовая кислота с уроном 5 |
| Pickups | `PickupItem.cs`: [Export] ItemType, coin/health/shield/speed/power через switch, Tween парения и исчезновения |
| HUD | `Scenes/UI.tscn` + `Hud.cs`: CanvasLayer, HBoxContainer/VBoxContainer, TextureProgressBar, HP, щит, монеты, счёт, остаток ускорения |
| Игровые состояния | `GameState.cs`: Menu/Playing/Paused/Won/Lost |
| Меню и результат | `MainMenu.tscn`, `GameOver.tscn`: переходы ChangeSceneToFile, счёт и монеты в результате |
| Object Pool | `BulletPool.cs` и `Bullet.cs`: 20 предварительно созданных импульсов, возврат с очисткой скорости и состояния |

Все игровые спрайты и тайлы созданы в SVG. Уровень строится в `Main._Ready()`, поэтому в редакторе отдельные узлы построенной карты появляются при запуске (Remote SceneTree).

## Запуск и экспорт

Godot 4.5 .NET + .NET SDK 8: открыть `project.godot`, Build, F5. Для экспорта установить официальные 4.5 .NET Export Templates, в Project → Export выбрать Windows Desktop или Linux. Выходной каталог — `build/windows` или `build/linux` (создать при необходимости). Для запуска отдельно от редактора сохранить весь экспортированный каталог, включая data_*.

## Проверка

Godot 4.5.stable.mono, .NET SDK 8.0.428. Сборка C# без предупреждений и ошибок. Автоматический тест на реальном движке проверил меню, запуск, движение и стену TileMap, подбор монет, HP/щит/силу/ускорение, урон шипов и кислоты, неуязвимость, патруль, атаку стража, перемещение ящика, пул, паузу, победу и поражение. 23 проверки прошли. Linux release собран и запущен headless; Windows x86-64 release экспортирован, но не запускался на Windows. Реальное мобильное устройство не тестировалось.

```bash
godot --headless --editor --import --quit
dotnet build
godot --headless --fixed-fps 60 --script res://Tests/smoke.gd
```

Используйте Godot .NET (вместо Standard). [Лог теста](Evidence/smoke.txt).

[Задание](https://yaroslavrychikin-crypto.github.io/Practika-3k/day-02.html).

Графический запуск на Linux (виртуальный X11-дисплей):

![Главное меню](Evidence/menu.png)

![Подземелье](Evidence/game.png)


[Общее оглавление практики — дни 1–8](../../README.md).
