"""Original Mosslet pixel art. Optional rebuild tool: Python + Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw
import math
import random

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "Sources/Mosslet/Art"
OUT.mkdir(exist_ok=True)
NEAREST = Image.Resampling.NEAREST
INK = "#293d37"
FUR = [("#91ba76", "#527e5e", "#d5e7a4"), ("#efa675", "#b66c63", "#ffe1a5"),
       ("#b3a3ce", "#8278ae", "#e5d9f3"), ("#79c2cd", "#508ca6", "#bceced")]
CREAM = "#fff1ca"

def sprite(kind, color, eyes, pose):
    im = Image.new("RGBA", (40, 40))
    d = ImageDraw.Draw(im)
    main, shade, light = FUR[color]
    def poly(points, fill, outline=INK):
        d.polygon(points, fill, outline=outline)
    def box(coords, fill): d.rectangle(coords, fill)
    def oval(coords, fill, outline=None): d.ellipse(coords, fill, outline)
    if kind == 0:
        poly([(14,31),(11,27),(11,22),(13,17),(16,13),(19,11),(23,11),(27,15),(29,20),(30,26),(28,30),(25,32),(17,32)], CREAM)
        poly([(12,24),(16,26),(19,23),(24,26),(29,22),(29,27),(26,30),(23,31),(16,30)], main, None)
        box((15,17,16,20), "#ffffff")
        box((20,15,22,16), light)
        box((22,20,23,21), shade)
        return im
    form = kind - 3
    baby = kind == 1
    if form == 0:  # rabbit ears
        poly([(11,19),(8,8),(9,3),(12,3),(16,9),(18,16)],main)
        poly([(20,16),(23,5),(26,2),(29,4),(28,11),(25,18)],main)
        d.line([(11,6),(12,10),(14,14)], "#eeb3a4", 2)
        d.line([(26,6),(24,12)], "#eeb3a4", 2)
    elif form == 1:
        oval((7,10,16,20), main, INK); oval((24,10,33,20), main, INK)
        oval((10,12,14,16), light); oval((27,12,30,16), light)
    elif form == 2:
        poly([(26,27),(31,26),(34,20),(36,20),(37,26),(34,31),(28,33)],shade)
        oval((9,13,15,19), main, INK); oval((25,13,31,19),main,INK)
    elif form == 3:
        for x,sgn in [(9,-1),(30,1)]:
            poly([(x,19),(x+sgn*4,13),(x+sgn*6,13),(x+sgn*5,18),(x+sgn*8,17),(x+sgn*8,20),(x+sgn*4,22),(x+sgn*7,25),(x+sgn*5,27),(x,24)], "#ed9f9d")
    elif form == 4:
        poly([(13,17),(10,10),(15,12),(16,7),(21,12),(23,8),(25,15)], "#e7ae67")
        poly([(13,26),(3,23),(5,29),(13,31)],shade)
    elif form == 5:
        for x,sgn in [(12,-1),(27,1)]:
            poly([(x,27),(x+sgn*8,28),(x+sgn*11,23),(x+sgn*11,12),(x+sgn*6,14),(x,20)], light)
            box((min(x+sgn*8,x+sgn*6),18,max(x+sgn*8,x+sgn*6),21), main)
        d.line([(17,17),(14,12),(13,10)], INK, 2); d.line([(23,17),(26,12),(27,10)],INK,2)
    elif kind == 2:
        poly([(19,17),(14,10),(15,7),(20,9),(22,13),(26,8),(29,9),(26,15)],"#77975b")
    elif baby:
        poly([(18,20),(16,16),(18,14),(22,18)], main)
    dx, dy = (2,3) if baby else (0,0)
    poly([(9+dx,21+dy),(11+dx,18+dy),(15+dx,16+dy),(25-dx,16+dy),(29-dx,18+dy),(31-dx,22+dy),
          (31-dx,28),(29-dx,31),(26,33),(14,33),(10+dx,31),(8+dx,28)],main)
    d.line([(10+dx,27),(12+dx,30),(16,32),(25,32),(28-dx,30)],shade,2)
    box((14+dx,19+dy,17+dx,19+dy),light)
    if form in (1,2): oval((15,24,26,30),CREAM)
    else: oval((16,28,24,31),light)
    feet = 1 if pose == 1 else 0
    box((13,32,17,34-feet), INK); box((24,32,28,33+feet), INK)
    box((14,32,16,33-feet),shade); box((25,32,27,32+feet),shade)
    y = 22 + (1 if baby else 0)
    for x in (16,25):
        if pose == 2 or eyes == 2:
            d.line([(x-1,y+1),(x,y),(x+1,y),(x+2,y+1)],INK)
        elif eyes == 1:
            box((x-1,y,x+2,y+1), INK); box((x,y-1,x+1,y+2),INK)
            box((x,y,x,y),"#fff8d8")
        else:
            box((x,y-1,x+1,y+2), INK); box((x,y-1,x,y-1),"#fff8d8")
    box((12+dx,y+3,14+dx,y+3), "#dc8e87"); box((27-dx,y+3,29-dx,y+3), "#dc8e87")
    if form == 4: poly([(19,y+2),(23,y+2),(21,y+5)],"#edb25f")
    elif pose == 3: oval((19,y+2,22,y+5),INK)
    else: d.line([(20,y+3),(21,y+4),(22,y+3)],INK)
    if form == 0:
        oval((28,27,34,32),CREAM,INK)
    if pose == 3:
        oval((27,27,32,32),"#df7771",INK); box((30,25,31,27),"#6c955c")
    if pose == 4:
        poly([(30,9),(30,7),(32,7),(33,8),(35,7),(36,8),(36,10),(33,13)],"#df857d",None)
    if pose == 5:
        oval((4,19,9,24),"#bde3db","#678f9b"); box((6,20,7,20),"#f9ffeb")
        oval((30,11,33,14),"#d4eeed","#799ca0")
    return im

def landscape(place, night):
    w,h = 240,106
    im = Image.new("RGB",(w,h))
    d = ImageDraw.Draw(im)
    rng = random.Random(92 + place)
    colors = [
        ("#8dc9bf","#f1e4ac","#96ba94","#6d9d76","#54856c","#b6cc7e","#799c66","#d8db98"),
        ("#8bc6cf","#ffe1b2","#a6c4b5","#79a0a1","#447f88","#afe0cb","#69ada8","#d9d8a4"),
        ("#8eaccb","#f6daba","#b3b1c8","#938ead","#777e9d","#c4cca4","#94aa91","#f6dfa7"),
    ][place]
    if night: colors = ("#293858","#758399","#52677d","#41546c","#35475b","#778e83","#576e69","#9dac87")
    top,low,far,mid,deep,grass,shadow,lit=colors
    rgb=lambda s: tuple(bytes.fromhex(s[1:]))
    a,b=rgb(top),rgb(low)
    for y in range(79):
        t=(y//4*4)/78
        d.line((0,y,w,y), fill=tuple(round(c+(e-c)*t) for c,e in zip(a,b)))
    sun="#ede1a7" if night else "#fff0b4"
    d.ellipse((161,13,181,33),sun)
    if night: d.ellipse((156,11,174,28),tuple(round(c+(e-c)*.22) for c,e in zip(a,b)))
    if night:
        for _ in range(37):
            x,y=rng.randrange(w),rng.randrange(38)
            d.point((x,y),"#e3dec0")
    def cloud(x,y,k):
        tone=far if night else "#f5e9ca"
        for a1,b1,c,e in [(0,5,32,7),(5,2,26,5),(11,0,19,4),(32,7,38,8)]:
            d.rectangle((x+a1*k,y+b1*k,x+c*k,y+e*k),tone)
    cloud(13,16,1); cloud(91,12,1); cloud(188,31,1)
    def ridge(base, amp, seed, tone, step=4):
        xs=list(range(-4,w+6,step))
        ys=[int(base+amp*math.sin(x/23+seed)+amp*.43*math.sin(x/9+seed)) for x in xs]
        points=[]
        for x,y in zip(xs,ys): points.extend([(x,y),(x+step,y)])
        d.polygon(points+[(w+4,h),(-4,h)],tone)
    ridge(51,7,2,far); ridge(65,9,4,mid)
    if place==1:
        d.rectangle((0,65,w,h),shadow)
        for i in range(115):
            x,y=rng.randrange(w),rng.randrange(65,105)
            d.line((x,y,x+rng.randrange(2,13),y),rng.choice([grass,lit,mid]))
    if place != 1:
        ridge(79,5,0,deep)
    def tree(x,base,size):
        foliage=[deep,mid,far] if night else [deep,("#6b9564" if place==0 else mid),("#94b57a" if place==0 else far)]
        d.rectangle((x-1,base-size//2,x+2,base),deep)
        for offset,ss in [(0,size),(-size//4,size*2//3),(size//4,size*3//4)]:
            cx=x+offset; cy=base-size//3-ss//2
            for yy in range(-ss//2,ss//2,2):
                bw=int(ss*.49*math.sqrt(max(0,1-(yy/(ss*.52))**2)))//2*2
                d.rectangle((cx-bw,cy+yy,cx+bw,cy+yy+1),foliage[0])
                if yy < ss//5 and bw>3: d.line((cx-bw,cy+yy,cx+bw-3,cy+yy),foliage[1],2)
            for i in range(ss//2):
                xx=cx+rng.randrange(-ss//4,ss//4+1); yy=cy+rng.randrange(-ss//3,1)
                d.line((xx,yy,xx+2,yy),foliage[2])
    if place==0:
        for x,base,sz in [(7,81,30),(31,76,13),(63,79,18),(198,77,18),(229,83,34)]: tree(x,base,sz)
    if place==2:
        for x,y,k in [(4,67,1),(65,59,1),(142,68,2),(204,55,1)]: cloud(x,y,k)
        for x,y in [(27,55),(190,45),(218,64)]:
            d.polygon([(x,y),(x+14,y),(x+11,y+5),(x+6,y+9)],deep)
            d.rectangle((x,y-1,x+14,y+1),grass)
    ridge(89,3,2,shadow); ridge(85,3,2,grass)
    if place==1:
        for x in range(0,43,5):
            y=85+rng.randrange(0,6)
            d.line((x,y,x-2,y-rng.randrange(8,15)),deep)
            d.line((x-2,y-12,x-2,y-8),"#aa795d",2)
    for _ in range(170):
        x,y=rng.randrange(w),rng.randrange(88,h)
        d.line((x,y,x+rng.randrange(1,4),y),rng.choice([lit,shadow,grass]))
    for x in [6,17,35,60,155,181,207,232]:
        y=rng.randrange(92,103)
        d.line((x,y,x+1,y-4),shadow); d.point((x-1,y-3),deep)
        if place!=1:
            d.rectangle((x,y-5,x+2,y-4), "#b6ada5" if night else "#f4b695")
    return im

if __name__ == "__main__":
    sheet=Image.new("RGBA",(40*6,40*9*4*3))
    for k in range(9):
        for c in range(4):
            for e in range(3):
                for p in range(6):
                    sheet.paste(sprite(k,c,e,p),(p*40,((k*4+c)*3+e)*40))
    sheet.save(OUT/"pets.png", optimize=True)
    for k,n in enumerate(["meadow","water","sky"]):
        for night in [False,True]:
            landscape(k,night).save(OUT/(n+("-night" if night else "")+".png"), optimize=True)
    icon=Image.new("RGBA",(64,64))
    mask=Image.new("L",icon.size)
    ImageDraw.Draw(mask).rounded_rectangle((3,3,60,60),radius=13,fill=255)
    patch=landscape(0,False).crop((93,27,157,91)).convert("RGBA")
    icon.paste(patch,(0,0),mask)
    pet=sprite(3,0,0,0).resize((50,50),NEAREST)
    icon.alpha_composite(pet,(7,7))
    icon.resize((1024,1024),NEAREST).save(ROOT/"Artwork/Icon.png")
