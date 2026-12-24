# Auto-import the original Lantern Run art when the editor starts with a fresh project.
from pathlib import Path
import runpy
import unreal

def import_original_assets(delta):
    if unreal.AssetRegistryHelpers.get_asset_registry().is_loading_assets():
        return
    unreal.unregister_slate_post_tick_callback(handle)
    try:
        if not unreal.EditorAssetLibrary.does_asset_exist('/Game/Generated/FB_Idle'):
            source = Path(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir())) / 'Tools' / 'import_assets.py'
            runpy.run_path(str(source), run_name='__main__')
            unreal.log('Lantern Run: original assets imported automatically.')
    except Exception as e:
        unreal.log_warning('Lantern Run asset import: ' + str(e) + ' (native geometry fallback remains available).')

handle = unreal.register_slate_post_tick_callback(import_original_assets)
