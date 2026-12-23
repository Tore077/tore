# Соңғы айдаһар

Аңыз жануарлар әлеміндегі 3D ойын, Windows-қа арналған. Картадағы 12 құрлықтың бәрі салынған:
айдаһармен ұшып барып, қонып, жаяу аралауға болады.

Сюжет: [docs/story.md](docs/story.md). Алғашқы ойналатын бөлік: [docs/birinshi-bolik.md](docs/birinshi-bolik.md)

## Басқару

| Перне | Әрекет |
|---|---|
| Тышқан | айдаһардың бағыты, айналаға қарау |
| W, S | жылдамырақ, баяуырақ (жаяу: алға, артқа) |
| A, D | бұрылу |
| Shift | екпін (жаяу: жүгіру) |
| Бос орын, C | жоғары, төмен (жаяу: секіру) |
| Тышқанның сол жағы не F | от |
| E | қону, түсу, міну |
| Q | айдаһарды шақыру |
| M | карта: орынды таңдап, бірден ұшып баруға болады |
| T | уақытты жылжыту |
| H | пернелерді көрсету |
| Esc | баптаулар |
| F1, F12 | жазуларды жасыру, суретке түсіру |

Xbox геймпады да істейді.

## Іске қосу

[Godot 4.4.1](https://godotengine.org/download/archive/4.4.1-stable/) бағдарламасымен `project.godot` файлын ашып, F5 бас.
Windows нұсқасын жинау: `godot --headless --export-release Windows build/SongyAidahar.exe`

Ескі 1-тарау (жаңа әлемге дейінгі нұсқа) сақтаулы: редакторда `main.tscn` ашып, F6 бас.

## Файлдар

- `world/`: жаңа әлем. `world.gd` бәрін жинайды, `ground.gd` жер, `places.gd` қалалар, `life.gd` жаратылыстар, `folk.gd` халық,
  `dragon.gd`, `eren.gd`, `player.gd` ұшу мен жүру, `ui.gd` мәзір мен карта, `quality.gd` графика деңгейлері.
- `world/data/`: `tools/world/` есептеп шығарған дайын мәлімет (биіктік, бояу, модельдер, орындар).
- `tools/world/`: әлемді жасайтын Python. Реті: `coast → relief → ground → ground2 → pack → props → places → paint → pack → scatter`,
  бөлек: `tiles, skins, skynoise, treepack, wyrm, beings, folk, sounds`. Аралық файлдары `build/world/` ішінде.
- `atlas/`: әлем картасы (`world.js` ішінде барлық орынның мәтіні).
- `main.tscn`, `scripts/`, `shaders/`, `models/`: ескі 1-тарау. `unreal/`: Unreal жобасының жоспары, тексерілмеген.
- `world/CREDITS.txt`: бөгде материалдар мен олардың лицензиясы.

## Тексеру

```
godot --headless --fixed-fps 30 --path . res://world/world.tscn -- --auto --windowed    # бот әлемді аралап шығады
godot --headless --fixed-fps 30 --path . res://main.tscn -- --bot=kill                  # ескі 1-тараудың боты
```

Белгілі бір жерді суретке түсіру: `godot --path . res://world/world.tscn -- "--shots=аты:x,y,биіктік,бағыт,еңіс,сағат" --out=ҚАЛТА`
(x, y карта бірлігімен, 1 бірлік = 10 м).
