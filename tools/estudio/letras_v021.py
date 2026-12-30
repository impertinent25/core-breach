"""Lua Doce. Dois cortes bitmap nativos desenhados para a interface 480×270.
Python com NumPy: python tools/estudio/letras_v021.py DESTINO_NOVO
Copie lua_cartaz.png e lua.json para assets/ui_v021.
"""
from pathlib import Path
import numpy as np
import zlib,struct,json,sys
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=False)
# Cada linha do desenho é um inteiro de 5 bits, lido da esquerda para a direita.
abc={
'A':[14,17,25,25,31,25,25],'B':[30,25,25,30,25,25,30],
'C':[14,17,24,24,24,17,14],'D':[30,25,25,25,25,25,30],
'E':[31,24,24,30,24,24,31],'F':[31,24,24,30,24,24,24],
'G':[15,16,24,27,25,25,15],'H':[25,25,25,31,25,25,25],
'I':[7,2,2,2,2,2,7],'J':[7,3,3,3,3,19,14],
'K':[25,25,26,28,26,25,25],'L':[12,12,12,12,12,12,15],
'M':[17,27,31,21,17,17,17],'N':[17,25,29,21,23,19,17],
'O':[14,17,25,25,25,17,14],'P':[30,25,25,30,24,24,24],
'Q':[14,17,25,25,25,18,13],'R':[30,25,25,30,26,25,25],
'S':[15,16,24,14,3,1,30],'T':[31,6,6,6,6,6,6],
'U':[25,25,25,25,25,17,14],'V':[17,17,17,25,10,10,4],
'W':[17,17,17,21,31,27,17],'X':[17,25,10,4,10,19,17],
'Y':[17,17,27,14,4,4,4],'Z':[31,3,6,4,12,24,31],
'0':[14,17,19,21,25,17,14],'1':[4,12,28,12,12,12,31],
'2':[14,17,3,6,12,24,31],'3':[30,3,3,14,3,3,30],
'4':[2,6,14,18,31,2,2],'5':[31,24,24,30,3,3,30],
'6':[14,24,24,30,25,25,14],'7':[31,3,6,12,12,12,12],
'8':[14,25,25,14,25,25,14],'9':[14,19,19,15,3,3,14],
'a':[0,0,14,1,15,25,15],'b':[24,24,30,25,25,25,30],
'c':[0,0,7,8,12,8,7],'d':[3,3,15,19,19,19,15],
'e':[0,0,14,17,31,24,15],'f':[3,4,15,4,4,4,4],
'g':[0,0,15,19,19,15,3,14],'h':[24,24,30,25,25,25,25],
'i':[2,0,6,2,2,2,3],'j':[1,0,3,1,1,1,1,6],
'k':[24,24,25,26,28,26,25],'l':[6,2,2,2,2,2,3],
'm':[0,0,26,21,21,21,21],'n':[0,0,30,25,25,25,25],
'o':[0,0,14,17,25,17,14],'p':[0,0,30,25,25,30,24,24],
'q':[0,0,15,19,19,15,3,3],'r':[0,0,11,12,12,12,12],
's':[0,0,7,8,6,1,14],'t':[0,4,15,4,4,4,3],
'u':[0,0,19,19,19,19,15],'v':[0,0,17,17,17,10,4],
'w':[0,0,17,17,21,21,10],'x':[0,0,17,10,4,10,17],
'y':[0,0,17,17,19,15,3,14],'z':[0,0,15,1,6,8,15],
' ':[] ,'.':[0,0,0,0,0,1,1],',':[0,0,0,0,0,1,1,2],
';':[0,0,1,0,0,1,1,2],':':[0,0,1,1,0,1,1],
'!':[1,1,1,1,1,0,1],'?':[14,17,3,6,4,0,4],
'-':[0,0,0,7],'+':[0,4,4,31,4,4],'/':[1,1,2,4,8,16,16],
'%':[25,25,2,4,8,19,19],'(':[1,2,2,2,2,2,1],')':[2,1,1,1,1,1,2],
"'":[1,1],'"':[5,5],'º':[6,9,9,6,0,15],'ª':[6,1,7,7,0,7],
'#':[10,10,31,10,31,10,10],'=':[0,0,31,0,31],'_':[0,0,0,0,0,0,31],
'*':[0,4,21,14,21,4],'&':[12,18,20,8,21,18,13],
'$':[4,15,20,14,5,30,4],'@':[14,17,23,21,23,16,14],
'<':[0,1,2,4,2,1],'>':[0,4,2,1,2,4],'[':[3,2,2,2,2,2,3],']':[3,1,1,1,1,1,3],
'|':[1]*7,'\\':[16,16,8,4,2,1,1],'…':[0,0,0,0,0,0,21],
'·':[0,0,0,1],'•':[0,0,2,7,2],'×':[0,17,10,4,10,17],
'↑':[4,14,21,4,4,4,4],'↓':[4,4,4,4,21,14,4],'→':[0,4,2,31,2,4],
'←':[0,4,8,31,8,4],'★':[0,4,4,31,14,27,17],'♥':[0,10,31,31,14,4],
'–':[0,0,0,31],'—':[0,0,0,31],'°':[2,5,2],
}
accents={'áéíóúý':[1,2],'àèìòù':[4,2],'âêîôû':[2,5],'ãõñ':[13,22],'äëïöü':[5,0]}
for s in "“”":abc[s]=abc['"']
for s in "‘’":abc[s]=abc["'"]
import unicodedata
def bitmap(c,accent=None):
    base=unicodedata.normalize("NFD",c)[0]
    rows=abc[base][:]
    if accent and base in 'ij':rows[0]=0
    w=max((x.bit_length() for x in rows),default=3)
    data=np.zeros((11,w),np.uint8)
    for y,row in enumerate(rows):data[y+3]=[(row>>n)&1 for n in reversed(range(w))]
    if c in "çÇ":
        data[10,w//2-1:w//2+1]=1
        data[9,w//2]=1
    if accent:
        aw=max(3,max(accent).bit_length()); a=(w-aw)//2
        for k,v in enumerate(accent):
            y=k+(2 if c.islower() else 0)
            data[y,a:a+aw]=[(v>>n)&1 for n in reversed(range(aw))]
    return data
glyphs={c:bitmap(c) for c in abc}
for group,accent in accents.items():
    for c in group+group.upper():glyphs[c]=bitmap(c,accent)
for c in 'çÇ':glyphs[c]=bitmap(c)
# Matrizes das letras de cartaz, 10 por 14. Hastes de 3px e contraformas abertas.
caps = {
'A':'0f0 1f8 3fc 39c 30c 30c 30c 3fc 3fc 3fc 30c 30c 30c 30c',
'B':'3f8 3fc 3fe 387 387 38e 3fc 3fc 38e 387 387 3fe 3fc 3f8',
'C':'07c 1fe 3ff 387 380 380 380 380 380 380 387 3ff 1fe 07c',
'D':'3f0 3fc 3fe 38e 387 387 387 387 387 387 38e 3fe 3fc 3f0',
'E':'3ff 3ff 3ff 380 380 380 3fc 3fc 380 380 380 3ff 3ff 3ff',
'F':'3ff 3ff 3ff 380 380 380 3fc 3fc 3fc 380 380 380 380 380',
'G':'0fe 1ff 3ff 380 380 380 39f 39f 387 387 387 3ff 1ff 0ff',
'H':'387 387 387 387 387 387 3ff 3ff 3ff 387 387 387 387 387',
'I':'3f 3f 1e 0c 0c 0c 0c 0c 0c 0c 0c 1e 3f 3f',
'J':'07f 07f 07f 007 007 007 007 007 007 387 387 3ff 1fe 0fc',
'K':'387 38f 39e 3bc 3f8 3f0 3e0 3f0 3f8 3bc 39e 38f 387 387',
'L':'e0 e0 e0 e0 e0 e0 e0 e0 e0 e0 e0 ff ff ff',
'M':'303 387 38f 3cf 3ff 3ff 3b7 3b7 387 387 387 387 387 387',
'N':'307 387 387 3c7 3c7 3e7 3f7 3bf 39f 38f 38f 387 387 383',
'O':'0fc 1fe 3ff 38f 387 387 387 387 387 387 3c7 3ff 1fe 0fc',
'P':'3f8 3fc 3fe 387 387 387 3fe 3fc 3f8 380 380 380 380 380',
'Q':'0fc 1fe 3ff 387 387 387 387 387 387 3a7 39e 3fe 1ff 0f3',
'R':'3f8 3fc 3fe 387 387 387 3fe 3fc 3f0 3b8 39c 38e 38f 387',
'S':'0fe 1ff 3ff 380 380 3c0 1fc 0fe 00f 007 007 3ff 3fe 3fc',
'T':'3ff 3ff 3ff 078 078 078 078 078 078 078 078 078 078 078',
'U':'387 387 387 387 387 387 387 387 387 387 3c7 3ff 1fe 0fc',
'V':'387 387 387 387 387 387 387 1ce 1ce 1ce 0fc 0fc 078 030',
'W':'387 387 387 387 387 387 387 3b7 3b7 3ff 3ff 3cf 387 303',
'X':'387 387 1ce 1ce 0fc 078 030 078 0fc 1ce 1ce 387 387 387',
'Y':'387 387 387 387 1ce 1ce 0fc 078 078 078 078 078 078 078',
'Z':'3ff 3ff 3ff 00f 01e 03c 078 0f0 1e0 3c0 380 3ff 3ff 3ff',
'0':'0fc 1fe 3ff 387 38f 397 397 3a7 3a7 3c7 387 3ff 1fe 0fc',
'1':'030 070 0f0 1f0 1f0 070 070 070 070 070 070 1fc 1fc 1fc',
'2':'0fc 1fe 3ff 387 007 00f 01e 07c 1f0 3c0 380 3ff 3ff 3ff',
'3':'3fc 3fe 3ff 007 007 00e 07c 07e 00f 007 007 3ff 3fe 3fc',
'4':'01e 03e 07e 0ee 1ce 38e 38e 3ff 3ff 3ff 00e 00e 00e 00e',
'5':'3ff 3ff 3ff 380 380 3fc 3fe 3ff 007 007 007 3ff 3fe 3fc',
'6':'07e 0fe 1fe 380 380 3fc 3fe 3ff 387 387 387 3ff 1fe 0fc',
'7':'3ff 3ff 3ff 00e 01e 01c 038 038 070 070 0e0 0e0 0e0 0e0',
'8':'0fc 1fe 3ff 387 387 1ce 0fc 1fe 387 387 387 3ff 1fe 0fc',
'9':'0fc 1fe 3ff 387 387 387 3ff 1ff 0ff 007 007 0fe 0fc 0f8'}
caps['A']='0fc 1fe 3ff 387 387 387 387 3ff 3ff 3ff 387 387 387 387'
caps.update({
'a':'0fc 1fe 007 1ff 3ff 387 387 3ff 1ff 0f7',
'b':'380 380 380 380 3fc 3fe 3ff 387 387 387 387 3ff 3fe 37c',
'c':'3f 7f fe e0 e0 e0 e0 fe 7f 3f',
'd':'007 007 007 007 0ff 1ff 3ff 387 387 387 387 3ff 1ff 0fb',
'e':'0fc 1fe 387 387 3ff 3ff 380 381 1ff 0fe',
'f':'1f 3f 38 38 ff ff 38 38 38 38 38 38 38 38',
'g':'0fb 1ff 3ff 387 387 387 3ff 1ff 0f7 007 1fe 1fc',
'h':'380 380 380 380 3fc 3fe 3ff 387 387 387 387 387 387 387',
'i':'0c 1e 0c 00 3c 3c 1c 1c 1c 1c 1c 1c 0f 07',
'j':'03 07 03 00 0f 0f 07 07 07 07 07 07 07 07 3e 3c',
'k':'380 380 380 380 387 38e 39c 3b8 3f0 3f0 3b8 39c 38e 387',
'l':'38 38 38 38 38 38 38 38 38 38 38 38 1f 0f',
'm':'1ce 3ff 3ff 333 333 333 333 333 333 333',
'n':'37c 3fe 3ff 387 387 387 387 387 387 387',
'o':'0fc 1fe 3ff 387 387 387 387 3ff 1fe 0fc',
'p':'37c 3fe 3ff 387 387 387 387 3ff 3fe 3fc 380 380',
'q':'0fb 1ff 3ff 387 387 387 387 3ff 1ff 0ff 007 007',
'r':'ef ff fe f0 e0 e0 e0 e0 e0 e0',
's':'7f ff e0 f0 7c 3e 0f 07 ff fe',
't':'30 30 70 70 ff ff 70 70 70 70 70 70 3f 1f',
'u':'387 387 387 387 387 387 387 3ff 1ff 0fb',
'v':'387 387 387 1ce 1ce 0fc 0fc 078 078 030',
'w':'303 303 333 333 333 333 333 3ff 3ff 1ce',
'x':'387 1ce 0fc 078 030 078 0fc 1ce 387 387',
'y':'387 387 387 387 387 387 1ff 0ff 007 00e 1fe 1fc',
'z':'3ff 3ff 01e 03c 078 0f0 1e0 3c0 3ff 3ff'})
def display(c,m):
    h,w=m.shape
    a=m.repeat(2,axis=0).repeat(2,axis=1)
    base=unicodedata.normalize('NFD',c)[0]
    if base in caps:
        for y,row in enumerate(caps[base].split()):
            start = 10 if base.islower() and base not in "bdfhijklt" else 6
            if base=="i" and c!=base and y<4:continue
            a[y+start]=[(int(row,16)>>n)&1 for n in reversed(range(w*2))]
        if c=="ç": a[19:22,2:5]=[[1,1,1],[0,1,1],[1,1,0]]
        if base in 'AHKLMNPRTFUVEWXY':
            for y,dy in ((6,1),(19,-1)):
                for x,dx in ((0,1),(2*w-1,-1)):
                    if a[y,x] and a[y,x+dx] and a[y+dy,x]:a[y,x]=0
    return a
atlas=np.zeros((34,len(glyphs)*12,4),np.uint8)
for i,(c,m) in enumerate(glyphs.items()):
    w=m.shape[1]
    atlas[:11,12*i:12*i+w]=m[:,:,None]*255
    atlas[12:34,12*i:12*i+2*w]=display(c,m)[:,:,None]*255
def png(path,a):
    def ch(t,d):return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
    h,w=a.shape[:2]; raw=b''.join(b'\0'+row.tobytes() for row in a)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>2I5B',w,h,8,6,0,0,0))+ch(b'IDAT',zlib.compress(raw,9))+ch(b'IEND',b''))
png(out/'lua_cartaz.png',atlas)
(out/'lua.json').write_text(json.dumps(dict(chars=''.join(glyphs),widths=[m.shape[1] for m in glyphs.values()]),ensure_ascii=False),encoding='utf8')
print(len(glyphs),'glifos')
