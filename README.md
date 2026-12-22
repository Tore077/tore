# Соңғы айдаһар

Аңыз жануарлар әлеміндегі 3D ойын. Аңшы Ерен соңғы айдаһардың балапанын тауып алады.
Балапан күшейген сайын оны ұмыта береді. Қазір 1-тарауы («Күл») дайын.

Толық сюжет: [docs/story.md](docs/story.md)

## Басқару

| Перне | Әрекет |
|---|---|
| WASD, тышқан | жүру, қарау |
| Shift | жүгіру |
| Тышқанның сол жағы | ұстап тұрып садақ тарту, жіберіп ату |
| Бос орын | жалтару |
| F немесе тышқанның оң жағы | айдаһардың оты |
| E | әрекет, сөйлесу, от басында демалу |
| M | карта |
| 1, 2, 3 | таңдау жасау |
| Esc, F11 | үзіліс, толық экран |

## Іске қосу

[Godot 4.4.1](https://godotengine.org/download/archive/4.4.1-stable/) бағдарламасымен `project.godot` файлын ашып, F5 бас.
Windows нұсқасын жинау: `godot --headless --export-release Windows build/SongyAidahar.exe`

## Файлдар

- `scripts/story.gd`: барлық диалог. Кодқа тимей өзгертуге болады.
- `scripts/main.gd`: басқару, камера, тәулік, тараудың барысы.
- `scripts/valley.gd`, `scripts/cave.gd`: әлем. `scripts/life.gd`: халықтар мен жануарлардың өмірі.
- `scripts/rig.gd`, `scripts/garb.gd`: модельдердің анимациясы мен киімі.
- `scripts/ui.gd`, `scripts/compass.gd`, `ui/`: экран, бағдар, карта.
- `models/`: Quaternius модельдері (CC0). `tools/make_sounds.py`: дыбыстарды синтездейді.

## Тексеру

```
godot --headless --path . --fixed-fps 30 -- --bot=kill          # бот ойынды соңына дейін ойнайды
godot --headless --path . --fixed-fps 30 -- --bot=free --lose   # әр шайқаста бір рет жеңіледі
godot --path . res://tests/input.tscn                           # пернетақта мен тышқан (сақталған ойынды өзгертеді)
```

Суретке түсіру: `tests/look.sh GODOT ҚАЛТА faces|world|more 1`
