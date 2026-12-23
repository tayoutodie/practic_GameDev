"""Generate original pixel art and PCM sounds for CoinQuest. Python 3 + Pillow."""
from PIL import Image, ImageDraw
from pathlib import Path
import math, wave, struct
root = Path(__file__).resolve().parents[1]
art = root / 'art'
sounds = root / 'assets/audio'
art.mkdir(exist_ok=True)
sounds.mkdir(exist_ok=True)

def sprite(name, w=24, h=24):
    im = Image.new("RGBA", (w,h))
    return im, ImageDraw.Draw(im)

def save(im, name):
    im.save(art / (name + '.png'))

def hero(name, leg1, leg2, arm, air=False):
    im,d=sprite(name,28,28)
    # Teal cloak, bronze helmet, bright visor and mechanical boots.
    d.polygon([(6,11),(18,10),(22,24),(5,24)], fill="#26354a")
    d.polygon([(6,12),(18,11),(20,21),(6,21)], fill="#317f88")
    d.rectangle((8,13,16,19), fill="#51afb1")
    d.rectangle((10,20,19,21), fill="#e2a853")
    d.rectangle((11,20,13,22), fill="#fff2b0")
    d.rectangle((8,5,21,13), fill="#344352")
    d.rectangle((10,4,19,6), fill="#d6984c")
    d.rectangle((9,6,20,11), fill="#b9783f")
    d.rectangle((12,7,21,9), fill="#14293b")
    d.rectangle((16,7,19,8), fill="#7ce7e2")
    d.rectangle((8,7,9,10), fill="#efc177")
    d.rectangle((17,12,22,14), fill="#e7bc74")
    d.rectangle((5,14+arm,9,17+arm), fill="#c18d54")
    d.rectangle((6,16+arm,9,18+arm), fill="#323a4f")
    d.rectangle((9+leg1,22-(2 if air else 0),12+leg1,25-(2 if air else 0)), fill="#26354a")
    d.rectangle((9+leg1,25-(2 if air else 0),14+leg1,26-(2 if air else 0)), fill="#e1a85b")
    d.rectangle((15+leg2,22+(0 if not air else -1),18+leg2,25+(0 if not air else -1)), fill="#26354a")
    d.rectangle((15+leg2,25+(0 if not air else -1),20+leg2,26+(0 if not air else -1)), fill="#a96c3f")
    save(im,name)

hero("hero_idle0",0,0,0)
hero("hero_idle1",0,0,1)
hero("hero_run0",-3,2,1)
hero("hero_run1",-1,1,-1)
hero("hero_run2",2,-3,1)
hero("hero_run3",1,-1,-1)
hero("hero_jump",-2,2,-2,True)

for ix in range(2):
    im,d=sprite("enemy")
    d.rectangle((4,9,19,19),fill="#3e2943")
    d.rectangle((5,8,18,17),fill="#a74b60")
    d.polygon([(6,8),(9,3+ix),(11,8)],fill="#ef875f")
    d.polygon([(14,8),(16,3+ix),(19,8)],fill="#ef875f")
    d.rectangle((7,11,17,14),fill="#231e36")
    d.rectangle((8,11,10,12),fill="#fbda84")
    d.rectangle((14,11,16,12),fill="#fbda84")
    d.rectangle((4+ix,19,8+ix,22),fill="#6b354c")
    d.rectangle((15-ix,19,19-ix,22),fill="#6b354c")
    save(im,"enemy"+str(ix))

im,d=sprite("coin")
d.ellipse((3,1,20,22),fill="#4f382b")
d.ellipse((5,2,19,20),fill="#c4853a")
d.ellipse((7,4,17,18),fill="#f6c75c")
d.rectangle((11,7,13,15),fill="#fff6ae")
d.point((9,5),fill="white")
save(im,"coin")
im,d=sprite("tile",24,24)
d.rectangle((0,0,23,23),fill="#263b54")
d.rectangle((1,1,22,22),fill="#35546a")
for x,y in [(2,5),(12,3),(7,13),(17,18)]:
    d.line((x,y,x+4,y),fill="#44687b",width=2)
d.rectangle((1,21,22,22),fill="#192d45")
save(im,"tile")
im,d=sprite("edge",24,4)
d.rectangle((0,0,23,3),fill="#398b89")
d.line((0,0,23,0),fill="#6ad9b7")
save(im,"edge")
im,d=sprite("lamp",12,12)
d.rectangle((5,1,7,5),fill="#a17750")
d.ellipse((3,4,9,10),fill="#eab866")
d.ellipse((5,6,7,8),fill="#fff2a5")
save(im,"lamp")
im = Image.new("RGBA",(4,4),"white")
save(im,"spark")

# Дальний план: слои камня и рассеянные кристаллы.
im,d=sprite("cave",256,144)
for y in range(144):
    k=y/143
    d.line((0,y,255,y),fill=(int(13+10*k),int(24+20*k),int(45+24*k),255))
d.polygon([(0,62),(26,88),(52,38),(77,71),(110,50),(140,92),(166,48),(191,89),(224,43),(255,67),(255,144),(0,144)],fill="#1b344c")
d.polygon([(0,103),(31,119),(63,88),(93,114),(121,95),(163,128),(192,98),(223,116),(255,83),(255,144),(0,144)],fill="#24445b")
for x,y in [(18,28),(45,47),(112,22),(176,54),(233,24)]:
    d.polygon([(x,y-6),(x+3,y),(x,y+5),(x-3,y)],fill="#4fa5a4")
    d.point((x,y-4),fill="#c7f5de")
save(im,"cave")

# Запечённый атлас, который можно обновить штатным TexturePacker.
names=sorted(art.glob("*.png"))
atlas=Image.new("RGBA",(512,256))
x=y=2; row_h=0; positions=[]
for file in names:
    part=Image.open(file).convert("RGBA")
    w,h=part.size
    if x+w+2>512:
        x=2;y+=row_h+4;row_h=0
    assert y+h+2<=256
    atlas.alpha_composite(part,(x,y))
    positions.append((file.stem,x,y,w,h))
    x+=w+4;row_h=max(row_h,h)
atlas.save(root/"assets/images/game.png")
lines=["game.png","size: 512,256","format: RGBA8888","filter: Nearest,Nearest","repeat: none"]
for name,x,y,w,h in positions:
    lines += [name,"  rotate: false",f"  xy: {x}, {y}",f"  size: {w}, {h}",f"  orig: {w}, {h}","  offset: 0, 0","  index: -1"]
(root/"assets/images/game.atlas").write_text("\n".join(lines)+"\n", encoding="utf-8")

rate=22050
def write(name,duration,signal):
    with wave.open(str(sounds/name),"wb") as file:
        file.setnchannels(1); file.setsampwidth(2); file.setframerate(rate)
        data = bytearray()
        for i in range(round(duration*rate)):
            t=i/rate
            value=int(max(-1,min(1,signal(t)))*32767)
            data.extend(struct.pack("<h",value))
        file.writeframes(data)

def beep(t, duration, freq, sweep):
    envelope=min(1,t/.01)*max(0,1-t/duration)**1.4
    return .28*envelope*math.sin(2*math.pi*(freq*t+sweep*t*t))
write("coin.wav",.18,lambda t: beep(t,.18,780,1800))
write("jump.wav",.20,lambda t: beep(t,.20,240,900))
write("hurt.wav",.26,lambda t: beep(t,.26,210,-180))
notes=[110,130.81,164.81,130.81,98,123.47,146.83,123.47,
       110,130.81,164.81,196,98,123.47,146.83,164.81]
def melody(t):
    step=.32
    idx=int(t/step)%len(notes)
    n=notes[idx]
    p=t%step
    env=min(1,p/.02)*max(0,1-p/step)**1.8
    return .12*env*(math.sin(2*math.pi*n*p)+.24*math.sin(2*math.pi*2*n*p))+.025*math.sin(2*math.pi*55*t)*math.sin(math.pi*p/step)**2
write("cavern.wav",.32*len(notes),melody)
