"""Run WITHIN Unreal Editor 5.5: Python Script Plugin > Execute Python Script.
Imports the atlas, creates Paper2D sprites and flipbooks and imports WAVs.
All asset references match LanternGame.cpp. Re-running reuses existing assets.
"""
import json
from pathlib import Path
import unreal

root = Path(unreal.Paths.project_dir()).resolve()
source = root / "ArtSource"
metadata = json.loads((source / "atlas.json").read_text(encoding="utf-8"))
folder = "/Game/Generated"
tools = unreal.AssetToolsHelpers.get_asset_tools()
unreal.EditorAssetLibrary.make_directory(folder)

def import_file(name):
    asset_name = Path(name).stem
    existing = unreal.load_asset(f"{folder}/{asset_name}")
    if existing is not None:
        return existing
    task = unreal.AssetImportTask()
    task.set_editor_property("filename", str(source / name))
    task.set_editor_property("destination_path", folder)
    task.set_editor_property("destination_name", asset_name)
    task.set_editor_property("automated", True)
    task.set_editor_property("save", True)
    tools.import_asset_tasks([task])
    asset = unreal.load_asset(f"{folder}/{asset_name}")
    if asset is None:
        raise RuntimeError(f"Import failed: {name}")
    return asset

def make(name, cls, factory):
    asset = unreal.load_asset(f"{folder}/{name}")
    if asset is None:
        asset = tools.create_asset(name,folder,cls,factory)
    if asset is None:
        raise RuntimeError(f"Cannot create {name}")
    return asset

texture=import_file("T_LanternAtlas.png")
texture.set_editor_property("filter", unreal.TextureFilter.TF_NEAREST)
texture.set_editor_property("mip_gen_settings", unreal.TextureMipGenSettings.TMGS_NO_MIPMAPS)
texture.set_editor_property("compression_settings", unreal.TextureCompressionSettings.TC_EDITOR_ICON)
texture.set_editor_property("never_stream", True)
texture.set_editor_property("srgb", True)
unreal.EditorAssetLibrary.save_loaded_asset(texture)
sprites={}
for key,region in metadata["regions"].items():
    x,y,w,h=region
    sprite=make("SPR_"+key, unreal.PaperSprite, unreal.PaperSpriteFactory())
    sprite.set_editor_property("source_texture",texture)
    sprite.set_editor_property("source_texture_dimension",unreal.Vector2D(384,320))
    sprite.set_editor_property("source_uv",unreal.Vector2D(x,y))
    sprite.set_editor_property("source_dimension",unreal.Vector2D(w,h))
    sprite.set_editor_property("pixels_per_unreal_unit",1.0)
    sprite.set_editor_property("pivot_mode",unreal.SpritePivotMode.BOTTOM_CENTER)
    # Character controller and coin overlap sphere are authoritative colliders.
    unreal.EditorAssetLibrary.save_loaded_asset(sprite)
    sprites[key]=sprite
for state,count in metadata["clips"].items():
    flipbook=make("FB_"+state,unreal.PaperFlipbook,unreal.PaperFlipbookFactory())
    flipbook.set_editor_property("frames_per_second", 12.0 if state in ("Run","Attack") else 6.0)
    frames=[]
    for i in range(count):
        frame=unreal.PaperFlipbookKeyFrame()
        frame.set_editor_property("sprite", sprites[f"{state}_{i}"])
        frame.set_editor_property("frame_run",1)
        frames.append(frame)
    flipbook.set_editor_property("key_frames",frames)
    unreal.EditorAssetLibrary.save_loaded_asset(flipbook)
import_file("S_Collect.wav")
import_file("S_Hit.wav")
unreal.log("Lantern Run: atlas, sprites, flipbooks and WAVs generated. Inspect sprite preview, then play.")
