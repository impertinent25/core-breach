from pathlib import Path
import json,sys
from PIL import Image, ImageDraw,ImageFont
import numpy as np
# Duas poses de preparação, contato, passagem e duas poses de retorno.
# Nas cartas L são dois ciclos e uma sequência de pouso por arma.
base=Path(__file__).resolve().parent
root=base.parent/'assets'/'sprites'
src=Path(sys.argv[1])
out=Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
a=json.loads((root/'isis.json').read_text())
assert (a['rows'],a['cols'],a['w'],a['h'])==(51,16,176,124)
def frame(token,pre=''):
 n,f=token.split('.'); f=int(f)
 if n=='j':return 808+f
 m=a['anims'][pre+n]
 assert f<m['n'],token
 return m['seq'][f] if 'seq'in m else m['start']+f
# sequência de origem e quadro mais expressivo, avanço e recuo dentro da mesma tomada
combo={
 'patas':'x1.1 x2.1 x3.2 f1.4 f4.7 f2.1 f4.11 pd.2 f3.2 pl.0',
 'sombrinha':'x1.1 x2.1 f1.3 x3.4 f3.2 f2.3 f4.4 pd.2 sp.1 pl.0',
 'foice':'x1.2 x2.1 x3.2 f1.5 f2.1 x2.2 f1.7 pd.2 x3.8 pl.0',
 'corda':'x1.2 f1.3 x2.2 x3.5 f3.2 f4.2 x3.9 pd.2 f4.5 pl.0',
 'varinha':'x1.1 x2.1 x3.3 f1.3 f4.3 f2.3 f3.6 pd.2 x2.2 pl.0',
 'guitarra':'x1.2 f1.2 x2.1 x3.4 f2.4 f4.4 f3.3 pd.2 f4.5 pl.0',
 'lapis':'p1.1 p3.5 p3.4 p4.2 p3.1 p3.2 p3.3 p2.2 p4.7 p3.6',
 'agua':'w1.0 j.0 w2.3 j.7 w2.4 j.3 j.4 j.2 j.5 j.6'}
prefix=dict(zip(combo,['pt_','sb_','fc_','cd_','vr_','gt_','','']))
combo['martelo']='s1.4 s3.1 s2.2 s1.8 s3.2 s2.3 pound.0 s1.7 pound.2 pound_land.0'
launch={
 'patas':'f1.1 f1.2 f1.4 f2.3 f2.4 f2.6',
 'sombrinha':'x2.1 x2.2 f2.3 f3.5 f3.2 f3.9',
 'foice':'f1.0 f1.2 x1.1 x1.2 f1.5 f2.2',
 'corda':'x2.0 x2.1 f4.2 f3.2 f1.5 x2.4',
 'varinha':'f1.1 f1.2 f1.3 f1.4 f4.3 f3.6',
 'guitarra':'f1.1 f2.3 f4.1 f1.4 f4.5 f4.6',
 'martelo':'s1.0 s1.1 s1.3 s1.5 s1.6 pound_land.0',
 'lapis':'p3.0 p3.1 p3.2 p3.3 p3.4 p3.5',
 'agua':'w2.0 w2.1 j.2 j.7 w2.4 w2.5'}
special={
 'patas':['f1.0 f1.1 f1.2 f1.4 f1.5 f1.6 x3.2 x3.3','f2.0 f2.1 f2.2 f2.4 f2.5 f2.6 f4.11 f4.10'],
 'sombrinha':['f1.1 f1.2 f1.3 f3.2 f3.7 f3.10 f3.11 f3.12','f2.5 f2.6 f2.7 f2.8 f2.9 f2.10 f2.11 f2.12'],
 'foice':['x1.0 x1.1 x1.2 x1.3 x2.0 x2.1 x2.2 x2.3','f2.0 f2.1 f2.2 f2.3 f2.4 f2.5 f2.6 f2.7'],
 'corda':['f4.0 f4.1 f4.2 f4.3 f4.4 f4.5 f4.6 f2.0','x3.0 x3.1 x3.2 x3.3 x3.4 x3.5 x3.6 x3.7'],
 'varinha':['f1.0 f1.1 f1.2 f1.3 f1.4 f1.5 f1.6 f1.7','f2.7 f2.8 f2.9 f2.10 f2.11 f2.10 f2.9 f2.8'],
 'guitarra':['f1.0 f1.1 f1.2 f1.3 f1.4 f1.5 f1.6 f1.7','f4.0 f4.1 f4.2 f4.3 f4.4 f4.5 f4.6 f4.7'],
 'martelo':['s1.1 s1.2 s1.3 s1.4 s1.5 s2.2 s2.3 s1.0','s2.0 s2.1 s2.2 s2.3 s2.4 pound.0 pound.2 pound_land.1'],
 'lapis':['p3.0 p3.2 p3.3 p3.4 p3.5 p3.6 p3.7 p1.3','p4.3 p4.5 p4.6 p4.7 p1.2 p1.3 p3.7 p3.0'],
 'agua':['w2.0 j.0 j.1 j.5 j.0 w1.0 w2.4 w2.8','w2.1 j.2 j.3 j.6 w2.4 j.7 w1.1 w1.0']}
d={}
def row(coords):return [frame(token,pre) for token in coords.split()]
for k,charge in launch.items():
 pre=prefix.get(k,'')
 tabs=[]
 for token in combo.get(k,'').split():
    name,hit=token.split('.');hit=int(hit)
    if name=='j':
        tabs.append(row({0:'w2.0 w1.0 j.0 j.1 j.0 w1.0',2:'w2.2 j.6 j.2 j.3 j.2 w2.4',3:'w1.0 j.2 j.3 j.2 w2.5 w1.1',4:'w2.2 w2.3 j.4 j.6 w2.5 w1.0',5:'j.4 j.0 j.5 j.1 w2.2 w1.1',6:'w2.0 j.2 j.6 j.7 w2.5 w2.8',7:'w2.0 w2.2 j.7 w1.1 w1.0 w2.1'}[hit]))
    else:
        m=a['anims'][pre+name]
        tabs.append([frame(name+'.'+str(max(0,min(m['n']-1,hit+i))),pre) for i in [-2,-1,0,1,2,3]])
 d[k]={'series':tabs,'charge':row(charge),'cards':[row(c) for c in special[k]]}
a['costas']=a['costas'][:808]+json.loads((src/'anchors.json').read_text())
assert len(a['costas'])==816
im=Image.open(root/'isis.png').convert('RGBA')
extra=Image.open(src/'classica.png')
im.paste(extra,(1408,6200))
tips={}
for key,val in d.items():
 for track in [*val['series'],val['charge'],*val['cards']]:
    for index in track:
        if index in tips:continue
        x=index%16*176;y=index//16*124
        pix=np.array(im.crop((x,y,x+176,y+124)))
        # Avanço do contorno dianteiro, sem amostrar enfeites dos trajes.
        yy,xx=np.nonzero(pix[:,:,3]>127)
        limit=xx.max()
        tips[index]=[int(limit-72),int(np.median(yy[xx>limit-3])-106)]
out.joinpath('curvas62.json').write_text(json.dumps(dict(moves=d,tips={str(k):v for k,v in tips.items()}),separators=(',',':')),encoding='utf8')
if '--build' in sys.argv:
    for path in [root/'isis.png',root/'isis_pecas.png',*sorted(root.glob('roupas/isis_*.png'))]:
        label=path.stem.removeprefix('isis_') if path.stem!='isis' else 'classica'
        skin=Image.open(path)
        patch=Image.open(src/(label+'.png'))
        assert patch.size==(1408,124)
        assert skin.size==(2816,6324),(path,skin.size)
        assert label=='pecas' or skin.crop((1408,6200,2816,6324)).getbbox() is None or skin.crop((1408,6200,2816,6324)).tobytes()==patch.tobytes(),label
        skin.paste(patch,(1408,6200))
        dest=out/path.relative_to(root)
        dest.parent.mkdir(exist_ok=True)
        skin.save(dest,compress_level=6)
        print(label,flush=True)
    (out/'isis.json').write_text(json.dumps(a,ensure_ascii=False),encoding='utf8')

if '--gallery' in sys.argv:
    names=['Martelo','Patas','Sombrinha','Foice','Corda','Varinha','Guitarra','Lápis','Água']
    data=[(x,d[x]) for x in ['martelo','patas','sombrinha','foice','corda','varinha','guitarra','lapis','agua']]
    o=Image.new('RGB',(1792,992),'#201a34')
    draw=ImageDraw.Draw(o)
    font=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',18)
    for i,n in enumerate(list(range(1,11))+['K','L1','L2','L3']):
        draw.text((182+i*118,20),str(n),font=font,fill='#fff4d3')
    for i,(k,v) in enumerate(data):
        pre=prefix.get(k,'')
        y=55+i*103
        draw.text((9,y+36),names[i],font=font,fill='#fff4d3')
        ids=[q[2] for q in v['series']]+[v['charge'][3],frame({'martelo':'special.8','agua':'w2.3','lapis':'p2.1'}.get(k,'sp.1'),pre),v['cards'][0][3],v['cards'][1][3]]
        for j,idx in enumerate(ids):
            x=130+j*118;ox=idx%16*176;oy=idx//16*124
            draw.rectangle((x,y,x+116,y+101),fill='#36304b' if j%2 else '#292843')
            tile=im.crop((ox,oy,ox+176,oy+124))
            tile=tile.crop(tile.getbbox())
            tile.thumbnail((116,100),Image.Resampling.NEAREST)
            o.paste(tile,(x+(116-tile.width)//2,y+90-tile.height),tile)
    o.save(out/'Armas.png')
