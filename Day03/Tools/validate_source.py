"""Static project check; does not compile Unreal."""
import ast, json, struct, wave, zlib
from pathlib import Path
root=Path(__file__).resolve().parents[1]
proj=json.loads((root/"PaperPractice.uproject").read_text())
assert proj["EngineAssociation"]=="5.5"
assert {"Paper2D","EnhancedInput","Niagara"}.issubset({x["Name"] for x in proj["Plugins"] if x["Enabled"]})
src=root/"ArtSource"
meta=json.loads((src/"atlas.json").read_text())
png=(src/"T_LanternAtlas.png").read_bytes()
assert png.startswith(b"\x89PNG\r\n\x1a\n")
w,h=struct.unpack(">II",png[16:24])
assert (w,h)==(384,320)
# PNG chunk integrity.
i=8
while i<len(png):
    size=int.from_bytes(png[i:i+4],"big")
    payload=png[i+4:i+8+size]
    assert zlib.crc32(payload)==int.from_bytes(png[i+8+size:i+12+size],"big")
    i+=12+size
regions=list(meta["regions"].values())
assert len(regions)==sum(meta["clips"].values())+2
for x,y,rw,rh in regions:
    assert min(x,y)>=0 and x+rw<=w and y+rh<=h
assert len(set(tuple(r) for r in regions))==len(regions)
for name in ["S_Hit","S_Collect"]:
    with wave.open(str(src/(name+".wav"))) as audio:
        assert audio.getnchannels()==1 and audio.getnframes()>0 and audio.getsampwidth()==2
for script in ["generate_art.py","import_assets.py","validate_source.py"]:
    ast.parse((root/"Tools"/script).read_text())
code=(root/"Source/PaperPractice/LanternGame.cpp").read_text()
for state in meta["clips"]:
    assert f"FB_{state}.FB_{state}" in code
for name in ("SPR_Coin","SPR_Crawler","S_Hit","S_Collect"):
    assert f"{name}.{name}" in code
for key in ["UEnhancedInputComponent","CreateWidget","SpawnActor","NewObject","SetPlaneConstraintNormal","SetTimer","SpawnSystemAtLocation"]:
    assert key in code
print(f"OK: project JSON, PNG CRC ({w}x{h}), {len(regions)} atlas regions, 2 WAVs, scripts syntax and asset paths.")
print("Static source and asset validation complete. Runtime evidence is documented separately in the practice reports.")
