# Соңғы айдаһар

Аңыз жануарлар әлеміндегі 3D ойын, Windows-қа арналған. Екі бөліктен тұрады, екеуі де бас мәзірде:

- **Ашық әлем** (`world/`): картадағы 12 құрлық. Айдаһармен ұшып барып, қонып, жаяу аралауға болады.
- **Сюжет: бірінші бөлік** (`world/tale.gd`): қойшының үйінен Гүлімаймен кездесуге дейін, сегіз көрініс, ашық әлемнің өзінде. Ескі нұсқасы `main.tscn` ішінде қалды.

Толық сюжет: [docs/story.md](docs/story.md). Бірінші бөліктің сценарийі: [docs/birinshi-bolik.md](docs/birinshi-bolik.md)

## Басқару

| Перне | Әрекет |
|---|---|
| | **Ашық әлем** |
| Тышқан | айдаһардың бағыты, айналаға қарау |
| W, S | қанат қағып жылдамдау, тежеу (жаяу: алға, артқа) |
| A, D | бұрылу |
| Shift | екпін; төмен қарап бассаң, қанатын жиып шүйіледі (жаяу: жүгіру) |
| Бос орын, C | жоғары, төмен (жаяу: секіру) |
| Тышқанның сол жағы не F | от |
| E | қону, түсу, міну |
| Q | айдаһарды шақыру |
| M | карта: орынды таңдап, бірден ұшып баруға болады |
| T | уақытты жылжыту |
| H | пернелерді көрсету |
| Esc | баптаулар |
| F1, F12 | жазуларды жасыру, суретке түсіру |
| | **Сюжет** |
| WASD, тышқан | жүру, қарау; дауылда: ұшу |
| Shift | жүгіру (шатқалда виверндер естиді) |
| E | әрекет: қол тигізу, отын алу, шөпке жату |
| Тышқанның сол жағы | ұстап тұрып садақ тарту, жіберіп ату |
| Тышқанның оң жағы | шатқалда тас лақтыру |
| F | шатқалда ұстап тұрып балапанды сипау |
| Бос орын | жалтару |
| Esc, F11 | үзіліс, толық экран |

## Сынақ алаңы: физикамен ұшатын айдаһар

«Сюжет» мәзіріндегі «Айдаһармен ұшу (сынақ)». Негізгі сюжетке кірмейді: графика мен физиканың жаңа бағытын байқап көруге арналған.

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
Windows нұсқасын жинау: `godot --headless --export-release Windows build/SongyAidahar.exe` Қасына `docs/OQY.txt` қос.

Ескі қысқы тарау: `godot --path . res://main.tscn -- --old`

## Файлдар: ашық әлем

- `world/`: жаңа әлем. `world.gd` бәрін жинайды, `ground.gd` жер, `places.gd` қалалар, `life.gd` жаратылыстар, `wild.gd` мен `critter.gd` жер аңдары мен құбыжықтар (орналасуы, мінезі; тексеру: `--auto=ang`, суреті: `tests/zoo.tscn`, `tests/herds.tscn`), `sacred.gd` қасиетті айдаһарлар (бес ата, ғибадат орны, бас ию; тексеру: `--auto=ata`, денелерінің суреті `tests/drakes.tscn`; суретке: `--shots=... --life [--foot --bow --hero --lord --over=fire]`), `folk.gd` халық,
  `mount.gd` физикамен ұшатын айдаһар (денесі `scripts/wyrm.gd`), `eren.gd`, `player.gd` ұшу мен жүру, `dragon.gd` ескі айдаһар (`-- --old-dragon`), `ui.gd` мәзір мен карта, `quality.gd` графика деңгейлері.
- `world/data/`: `tools/world/` есептеп шығарған дайын мәлімет (биіктік, бояу, модельдер, орындар).
- `tools/world/`: әлемді жасайтын Python. Реті: `coast → relief → ground → ground2 → pack → props → places → paint → pack → scatter`,
  бөлек: `tiles, skins, skynoise, treepack, wyrm, beings, sounds, sounds_mist` (соңғысы: қоңырау, қорыл, бесік жыры). Аралық файлдары `build/world/` ішінде.
  `people.py` (адамдар, MakeHuman) пен `sew.py` (шапан, жаға, бұрым), `crowd.py` (қала халқының жеңіл денелері, `people.py`-ға сүйенеді), `leaves.py` (жапырақ, ағаштың басы, алыс ағаштың суреті, орман өсімдігі; `crown`-нан кейін `far`-ды да қайта іске қос), `walls.py` (үйдің сегіз материалы), `texts.py` (атлас мәтіні ғана өзгерсе).
  Заттар: `props_a.py` (үй, жәшік, арба), `props_b.py` (ірі құрылыс, Жүрексағат), `props_c.py`, `props_d.py` (қойшының үйі), `props_e.py` (сюжеттің ұсақ заттары), `props_f.py` (батпақ, қайықтар, шамдар, Қайсардың заттары, түстегі үйлер), ортақ бөлшектері `bits.py`. Бәрін жинайтын `props.py`. Көру: `godot --path . res://tests/things.tscn -- --out=ҚАЛТА --only=tos,tor` (әр зат үш жақтан).
- `skin.gdshader`, `person.gdshader`, `hair.gdshader`: адамның терісі, киімі, шашы (денесін `look.gd` құрайды, `rig.gd` қозғайды). `world/fx.gd`: кино әсерлері (күн сәулесі, шаң, кино түсі), әрқайсысының баптауда қосқышы бар, тексеру: `--auto=aser`.
- `face.gdshaderinc`: беттің қалыптары (жақ, күлкі, мұң, қабақ, ерін). `speech.gd`: сөйлеген адамның аузы, көңіл күйі, тыңдағанның көзі мен басы, қол қимылы. `lens.gd`: әңгіме камерасы, сөйлегеннің бетіне өзі жақындайды. Көру: `godot --path . res://tests/people.tscn -- --out=ҚАЛТА --only=eren "--face=.4,0,0,0,0;0,1,0,0,0"` (жақ, күлкі, мұң, қабақ, ерін).
- `atlas/`: әлем картасы (`world.js` ішінде барлық орынның мәтіні).
- `unreal/`: Unreal жобасының жоспары, тексерілмеген.
- `world/CREDITS.txt`: бөгде материалдар мен олардың лицензиясы.

## Файлдар: сюжет

- Ашық әлемдегі сюжет: `world/tale.gd` (алғашқы сегіз көрініс және ортақ құралдар: кадр, диалог, өлшеуіш), `world/deep.gd` (Терең Тау), `world/mist.gd` (Тұман мен Қайсар). Мәтіндері: `scripts/story1.gd`, `story2.gd`, `story3.gd`, кодқа тимей өзгертуге болады. Сценарийлері: `docs/birinshi-bolik.md`, `docs/tuman.md`.
- Төмендегісі ескі нұсқа (`main.tscn`), мәтінін `story1.gd`-мен бөліседі:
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
godot --headless --fixed-fps 30 --path . res://world/world.tscn -- --auto --windowed    # бот әлемді аралап шығады
godot --headless --fixed-fps 30 --path . res://world/world.tscn -- --auto=suiet --windowed    # сюжетті басынан аяғына дейін ойнайды
#   --from=home|den|hatch|gorge|pyraq|storm|shore|trail|forge|clock|rise|fog|dream|wake: осы көріністен; --one: тек соны; --all: бес естелікті де жинайды; --rough: ұқыпсыз ойнап, жеңілуді тексереді; --auto=mazir: сақтау мен жалғастыру
#   --stage=n: көріністің ішіндегі n-ші жерден (shore: boss, meet; fog: 1-5 шам; dream: 1 Түйме, 2 Гүлімай, 3 Қайсар, 4 есік, 5 қашу, 6 қоңырау)
#   --pics --every=4 --q=1 --out=қалта: әр 4 секунд сайын сурет (headless емес); --pics --at=3,12.5: тек осы секундтарда, тез;
#   --pics --lines --near=60: айтылған әр сөзге бір сурет, алысты салмайды
GODOT=godot tools/check/story.sh fog:--one "fog:--one --rough" dream:--one wake:--one      # бірнеше көріністі қатар тексереді
godot --headless --fixed-fps 60 --path . -s tests/soar.gd      # айдаһардың жылдамдығы, қонуы, шақырғанда келуі: шын жерде өлшейді
godot --headless --path . --fixed-fps 30 res://main.tscn -- --bot=part1         # бот бірінші бөлікті таза өтеді
godot --headless --path . --fixed-fps 30 res://main.tscn -- --bot=loud          # қателесіп ойнайды: өлім мен қайта тұруды тексереді
godot --headless --path . --fixed-fps 60 res://main.tscn -- --bot=yard          # автопилот: ұшу, соғу, от, қону, жүру
godot --headless --path . --fixed-fps 30 res://main.tscn -- --bot=kill          # ескі тарау
godot --headless --path . -s tests/walk.gd                       # ойыншы тұрып қалатын жер бар ма
xvfb-run godot --path . --rendering-method gl_compatibility res://tests/input1.tscn -- --at=gorge   # нақты пернелер мен тышқан
```

Бір көріністен бастау: `--from=home|den|hatch|gorge|pyraq|storm|shore`.
Жаңа әлемдерді суретке түсіру: `tests/view.sh GODOT ҚАЛТА "аты|әлем|камера|нысана|fov|кейіпкерлер"`
Ескі әлемді суретке түсіру: `tests/look.sh GODOT ҚАЛТА faces|world|more 1`

Белгілі бір жерді суретке түсіру: `godot --path . res://world/world.tscn -- "--shots=аты:x,y,биіктік,бағыт,еңіс,сағат" --out=ҚАЛТА`
(x, y карта бірлігімен, 1 бірлік = 10 м). Соңына `,3,фаза` қоссаң, қасында Ерен тұрады. Қосымшасы: `--no=rays,dust,film` әсерлерді өшіреді, `--load` үшбұрыш санын жазады, `--q=0..3` сапа, `--still --dist=2.4` жақын кадр.
