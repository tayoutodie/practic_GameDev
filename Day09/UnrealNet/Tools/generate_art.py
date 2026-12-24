"""Generate original pixel-art atlas and synthesized gameplay audio. Requires Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw
import json, math, struct, wave
ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "ArtSource"
OUT.mkdir(exist_ok=True)
clips = {"Idle":4,"Run":6,"Jump":2,"Fall":2,"Attack":4,"Hit":2,"Death":4}
atlas = Image.new("RGBA", (384, 320), (0,0,0,0))
metadata = {}
idx=0
for state,count in clips.items():
    for frame in range(count):
        img=Image.new("RGBA",(64,64)); d=ImageDraw.Draw(img)
        x,y=32,35
        bob=[0,-1,-2,-1][frame%4] if state in ("Run","Idle") else 0
        if state=="Jump": bob=-4
        if state=="Fall": bob=2
        if state=="Death": bob=frame*6
        skin=(115,223,227,255) if state!="Hit" else (255,111,95,255)
        outline=(12,28,47,255)
        d.rounded_rectangle((x-17,y-14+bob,x+15,y+17+bob),4,fill=outline)
        d.rectangle((x-14,y-11+bob,x+12,y+13+bob),fill=skin)
        d.rectangle((x-13,y-8+bob,x+11,y+2+bob),fill=(34,74,95,255))
        d.rectangle((x+3,y-6+bob,x+9,y-2+bob),fill=(251,221,92,255))
        d.rectangle((x-12,y+15+bob,x+9,y+19+bob),fill=(39,77,91,255))
        stride=([0,5,8,2,-5,-8][frame%6] if state=="Run" else 0)
        if state in ("Jump","Fall"): stride=4
        if state!="Death":
            d.rectangle((x-11+stride,y+18+bob,x-4+stride,59),fill=outline)
            d.rectangle((x+4-stride,y+18+bob,x+11-stride,59),fill=outline)
        d.line((x,y-15+bob,x,y-22+bob),fill=outline,width=3)
        d.rectangle((x-2,y-24+bob,x+3,y-21+bob),fill=(250,215,84,255))
        if state=="Attack":
            d.line((x+12,y+9,x+27,y-6+frame*6),fill=(251,222,97,255),width=5)
        if state=="Death":
            img=img.rotate(12*frame, resample=Image.Resampling.NEAREST)
        left=idx%6*64; top=idx//6*64
        atlas.paste(img,(left,top)); metadata[f"{state}_{frame}"]=[left,top,64,64]
        idx+=1
# coin and crawler, use same texture regions for fewer texture switches.
tile=Image.new("RGBA",(64,64)); d=ImageDraw.Draw(tile)
d.ellipse((17,17,47,47), fill=(65,45,24,255)); d.ellipse((20,20,44,44), fill=(251,194,61,255))
d.rectangle((27,25,36,39),fill=(255,238,160,255))
for name,img in [("Coin",tile)]:
    left=idx%6*64; top=idx//6*64; atlas.paste(img,(left,top)); metadata[name]=[left,top,64,64]; idx+=1
tile=Image.new("RGBA",(64,64)); d=ImageDraw.Draw(tile)
d.rounded_rectangle((5,20,59,61),radius=10,fill=(61,23,53,255)); d.rounded_rectangle((8,23,56,57),radius=9,fill=(211,76,108,255))
d.rectangle((15,35,23,42),fill=(250,220,133,255)); d.rectangle((38,35,46,42),fill=(250,220,133,255))
left=idx%6*64; top=idx//6*64; atlas.paste(tile,(left,top)); metadata["Crawler"]=[left,top,64,64]
atlas.save(OUT/"T_LanternAtlas.png")
(OUT/"atlas.json").write_text(json.dumps({"clips":clips,"regions":metadata},indent=2),encoding="utf-8")
for name,base,length in [("S_Collect",880,.16),("S_Hit",160,.22)]:
    rate=22050; total=int(rate*length)
    with wave.open(str(OUT/(name+".wav")),"wb") as w:
        w.setparams((1,2,rate,total,"NONE","not compressed"))
        frames=[]
        for i in range(total):
            t=i/rate; env=(1-i/total)**2
            phase=math.tau*(base*t + (100*t*t if name=="S_Collect" else -110*t*t))
            frames.append(struct.pack("<h",int(10000*math.sin(phase)*env)))
        w.writeframes(b"".join(frames))
print(f"Atlas generated: {len(metadata)} regions; {len(clips)} clips.")
