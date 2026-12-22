# Жоба ашылғанда Unreal осы файлды өзі іске қосады.
# Карта әлі жоқ болса, оны бір рет құрады. Бар болса, ештеңеге тимейді.
import unreal

_state = {"ticks": 0, "handle": None}


def _wait(_dt):
    _state["ticks"] += 1
    if _state["ticks"] < 90 or unreal.AssetRegistryHelpers.get_asset_registry().is_loading_assets():
        return
    unreal.unregister_slate_post_tick_callback(_state["handle"])
    if not unreal.EditorAssetLibrary.does_asset_exist("/Game/Maps/Tylsym"):
        import build_map
        build_map.main()


_state["handle"] = unreal.register_slate_post_tick_callback(_wait)
