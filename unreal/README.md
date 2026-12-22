# Unreal Engine 5.6 нұсқасы

`SongyAidahar/SongyAidahar.uproject` ашылғанда `Content/Python/init_unreal.py` картаны бір рет өзі құрады.

- `Content/Python/build_map.py`: импорт, материалдар, жарық, екі деңгей, айдаһармен ұшу.
- `WorldData/`: `tools/make_world.py` (жер, орман, өзен) мен `tools/export_props.gd` (үйлер, нысандар) шығарған деректер.
- `tests/run_fake.py`: скриптті Unreal-сыз тексереді. `pip download unreal-stub==0.3` ішіндегі `unreal.py` керек.
- `tests/check_hlsl.py`: материал кодтарын Microsoft DXC-пен компиляциялайды.
- `../tools/preview_unreal.gd`: картаны Godot-та шамамен көрсетеді.
