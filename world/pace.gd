class_name WPace
## Ойын баяуласа, графиканы түсіреді, жеңілдесе, қайтарады. Ойыншы таңдаған деңгей файлда өзгермейді: drop тек осы ойнауға.
## Бір сәттік кідіріс (шейдердің жиналуы, жүктелу) есепке алынбайды: қатарынан SPAN секунд бойы кадрлардың жартысынан көбі баяу болуы керек.
const WARM := 25.0                   # ойын ашылған соңғы алғашқы секундтар: шейдер жиналып жатады
const SPAN := 8.0
const LOW := 1.0 / 32.0              # осыдан баяу болса, бір саты түседі
const WORST := 1.0 / 20.0            # ең төмен саты тек осыдан баяу болса ғана
const EASY := 1.0 / 56.0             # осыдан жылдам болса, бір саты қайтады
var drop := 0
var _t := 0.0
var _w: PackedFloat32Array = []
var _sum := 0.0
var _wait := 0.0                     # қайтаруға асықпаймыз: әйтпесе сапа ары-бері секіреді
var _hold := 30.0
var _rose := false

func reset() -> void:
	_w.clear()
	_sum = 0.0

## q: ойыншы таңдаған деңгей. Қайтарады: -1 түсті, 1 көтерілді, 0 өзгермеді
func feed(dt: float, q: int) -> int:
	_t += dt
	_wait += dt
	if _t < WARM:
		return 0
	if dt > .25:                     # тоқтап қалу: жүктеу не терезені ауыстыру
		return 0
	_w.append(dt)
	_sum += dt
	if _sum < SPAN:
		return 0
	var s := _w.duplicate()
	s.sort()
	var mid := s[s.size() / 2]
	reset()
	var now := clampi(q - drop, 0, 3)
	if mid > (WORST if now <= 1 else LOW) and now > 0:
		if _rose and _wait < _hold * 2.0:
			_hold = 600.0            # қайтарып көрдік, көтермеді: енді жиі тырыспаймыз
		drop += 1
		_rose = false
		_wait = 0.0
		return -1
	if drop > 0 and mid < EASY and _wait > _hold:
		drop -= 1
		_rose = true
		_wait = 0.0
		return 1
	return 0
