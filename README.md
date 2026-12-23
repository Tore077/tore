# Соңғы айдаһар

> Басқа чатта жалғастыру үшін алдымен [JALGHASTYR.md](JALGHASTYR.md) файлын оқы. Папканы жаңарту: `JANARTU.bat`.
>
> **Ойнағың келсе:** `oiyn/SongyAidahar-Windows.zip` файлын ашып, ішіндегі `SongyAidahar.exe` файлын қос.

Аңыз жануарлар әлеміндегі 3D ойын. Мыңдаған жыл өле алмаған қойшы Ерен туған жеріне қайтып,
соңғы сиқырлы айдаһардың балапанын алып шығады. Қазір бірінші бөлігі ойналады: көл жағасынан Қыраумен кездесуге дейін, жеті көрініс.

Толық сюжет: [docs/story.md](docs/story.md). Бірінші бөліктің сценарийі: [docs/birinshi-bolik.md](docs/birinshi-bolik.md)

## Басқару

| Перне | Әрекет |
|---|---|
| WASD, тышқан | жүру, қарау; дауылда: ұшу |
| Shift | жүгіру (шатқалда виверндер естиді) |
| E | әрекет: қол тигізу, отын алу, шөпке жату |
| Тышқанның сол жағы | ұстап тұрып садақ тарту, жіберіп ату |
| Тышқанның оң жағы | шатқалда тас лақтыру |
| F | шатқалда ұстап тұрып балапанды сипау |
| Бос орын | жалтару |
| Esc, F11 | үзіліс, толық экран |

## Сынақ алаңы: физикамен ұшатын айдаһар

Бас мәзірдегі «Айдаһармен ұшу (сынақ)». Негізгі сюжетке кірмейді: графика мен физиканың жаңа бағытын байқап көруге арналған.

| Перне | Әрекет |
|---|---|
| Бос орын | жерден секіріп көтерілу, ауада күшті қағу |
| Тышқан | қайда қарасаң, айдаһар сонда бұрылады |
| W | қанат қағып жылдамдау; жерде: жүру (Shift: жүгіру) |
| S | тежеу, жерге жақын жерде: қону |
| Shift | қанат жиып шүйілу |
| Тышқанның сол жағы | от |

## Іске қосу

[Godot 4.4.1](https://godotengine.org/download/archive/4.4.1-stable/) бағдарламасымен `project.godot` файлын ашып, F5 бас.
Windows нұсқасын жинау: `godot --headless --export-release Windows build/SongyAidahar.exe`

Ескі қысқы тарау: `godot --path . -- --old`

## Файлдар

- `scripts/story1.gd`: бірінші бөліктің барлық диалогы. Кодқа тимей өзгертуге болады.
- `scripts/part1.gd`: жеті көріністің барысы мен механикасы.
- `scripts/main.gd`: басқару, камера, шайқас. `scripts/ui.gd`, `ui/`: экран.
- `scripts/land.gd`: ашық жердің негізі (рельеф, шөп, шырша, су). `jaylau.gd`, `coast.gd` осыдан шығады.
- `scripts/den.gd`: Ұланның үңгірі. `scripts/storm.gd`: дауыл.
- `scripts/ulan.gd`, `pyraq.gd`, `qyrau.gd`, `vivern.gd`, `dragon.gd`, `hero.gd`: кейіпкерлер.
- `scripts/wyrm.gd`: ересек айдаһар. Мүсіні де, қозғалысы да кодпен: көтеру күші, қанат соғысы, құйрық, аяқ (дайын анимациясы жоқ).
- `scripts/yard.gd`, `scripts/fort.gd`: сынақ алаңы, қирайтын құрылыстар мен от. Физика: Godot-қа кірістірілген Jolt.
- `scripts/rig.gd`, `scripts/garb.gd`: модельдердің анимациясы, бедері, киімі.
- `models/`: Quaternius модельдері (CC0). `tools/make_textures.py`, `tools/make_sounds.py`: текстура мен дыбысты есептеп шығарады.
- Ескі тарау: `story.gd`, `valley.gd`, `cave.gd`, `life.gd`, `boss.gd`, `drake.gd`, `goblin.gd`, `wolf.gd`, `compass.gd`.

## Тексеру

```
godot --headless --path . --fixed-fps 30 -- --bot=part1         # бот бірінші бөлікті таза өтеді
godot --headless --path . --fixed-fps 30 -- --bot=loud          # қателесіп ойнайды: өлім мен қайта тұруды тексереді
godot --headless --path . --fixed-fps 60 -- --bot=yard          # автопилот: ұшу, соғу, от, қону, жүру
godot --headless --path . --fixed-fps 30 -- --bot=kill          # ескі тарау
godot --headless --path . -s tests/walk.gd                       # ойыншы тұрып қалатын жер бар ма
xvfb-run godot --path . --rendering-method gl_compatibility res://tests/input1.tscn -- --at=gorge   # нақты пернелер мен тышқан
```

Бір көріністен бастау: `--from=home|den|hatch|gorge|pyraq|storm|shore`.
Жаңа әлемдерді суретке түсіру: `tests/view.sh GODOT ҚАЛТА "аты|әлем|камера|нысана|fov|кейіпкерлер"`
Ескі әлемді суретке түсіру: `tests/look.sh GODOT ҚАЛТА faces|world|more 1`
