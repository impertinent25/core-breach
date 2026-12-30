"""Append 12 frames to the 24 original kick cells. Run with Blender output directory as argument."""
from pathlib import Path
import sys,json,math
from PIL import Image,ImageDraw
src=Path(sys.argv[1])
root=Path(__file__).resolve().parent.parent/'assets/chutes'
meta=json.loads((root/'chutes.json').read_text())
meta['rows']=6
meta['costas']=meta['costas'][:24]+json.loads((src/'anchors.json').read_text())
for i,id in enumerate(['joelho61','queda61']):
    meta['anims'][id]=dict(start=24+6*i,n=6,loop=False,fps=24)
def save(p,extra,rows):
    orig=Image.open(p).convert('RGBA')
    assert orig.width==extra.width and orig.height>=rows
    im=Image.new('RGBA',(orig.width,rows+extra.height))
    im.paste(orig.crop((0,0,orig.width,rows)))
    im.paste(extra,(0,rows))
    im.save(p)
for p in sorted(root.glob('*.png')):
    if p.stem=='tracos':continue
    if not (src/p.name).exists():
        if '--partial' in sys.argv:continue
        raise FileNotFoundError(p.name)
    extra=Image.open(src/p.name)
    assert extra.size==(864,248)
    if p.stem!='pecas':
        for j in range(12):
            x=j%6*144
            y=j//6*124
            box=extra.crop((x,y,x+144,y+124)).getbbox()
            assert box and min(box[:2])>0 and box[2]<144 and box[3]<124,(p,j,box)
    save(p,extra,496)
(root/'chutes.json').write_text(json.dumps(meta,ensure_ascii=False),encoding='utf8')
traces=Image.new('RGBA',(576,160))
for i in range(6):
    for row in range(2):
        cell=Image.new('RGBA',(96,80))
        d=ImageDraw.Draw(cell)
        for j in range(2):
            pts=[]
            for a in range(24):
                t=max(0,min(1,.28+i*.155-a*.018))
                if row==0:x,y=25+32*math.sin(t*1.83),60-40*t
                else:x,y=24+40*math.sin(t*1.87),12+57*t*t
                pts.append((round(x-j*5),round(y)))
            alpha=[115,204,255,240,135,60][i]
            d.line(pts,fill=(*((119,245,237) if j else (255,179,73)),alpha),width=1 if j else 3)
            if not j:d.line(pts[:16],fill=(255,252,195,alpha),width=1)
        traces.paste(cell,(96*i,80*row))
save(root/'tracos.png',traces,320)
print('Montagem concluída')
