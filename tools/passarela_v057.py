"""Passarela do telhado. Cinco quadros de 124x60. Origem do piso: 2,6.
Exportar por python passarela_v057.py CAMINHO.png (Pillow).
A dimensão de contato é 80 × 24 unidades projetadas em 120 × 34 pixels."""
from pathlib import Path
from PIL import Image,ImageDraw
import sys

def frame(i):
    img=Image.new('RGBA',(124,60))
    draw=ImageDraw.Draw(img)
    def bar(x,y,w,h,c):
        draw.rectangle((x,y,x+w-1,y+h-1),fill='#'+c)
    def pin(x,y):
        bar(x-2,y-1,5,3,'17213c')
        bar(x-1,y-2,3,5,'17213c')
        bar(x-1,y-1,3,3,'b16a43')
        bar(x-1,y-1,2,2,'ffdf8c')
        bar(x-1,y-1,1,1,'fff9ca')
    def wing(x,y,k):
        # Mão francesa em degraus de um pixel, com rebite de bronze.
        for row in range(8):
            bar(x+row,y+row,25-2*row,1,'1b1530')
            if row<6:
                bar(x+row+2,y+row,21-2*row,1,'454373')
                bar(x+row+4,y+row,17-2*row,1,'262342')
                bar(x+row+4,y+row,2,1,'625689')
        pin(x+12,y+3)
    if i==4:
        # Sem tampo quando o jato desarma a plataforma.
        for x,y in [(10,19),(33,35),(89,26),(109,39),(63,16)]:
            bar(x-1,y,3,3,'6886ad99')
            bar(x,y-2,1,4,'a4eceacc')
            bar(x,y,2,1,'fff7e6cb')
        return img
    wing(12,43,i)
    wing(87,43,i)
    # Tampo contínuo entre os dois limites exatos do piso.
    bar(2,6,120,37,'111529')
    bar(3,7,118,32,'224368')
    bar(4,8,116,30,'26476b')
    bar(4,9,116,27,'1c3152')
    for j in range(5):
        y=10+5*j
        bar(5,y,114,4,'304b73' if j%2==0 else '30476d')
        bar(5,y,114,1,'41618a')
        for x in range(12+(j%2)*5,113,10):
            for k in range(3):
                bar(x+k,y+3-k,2,1,'1f3456')
                bar(x+k+2,y+3-k,1,1,'43618a')
    # Moldura reta e cantoneiras. A iluminação acompanha a pisada.
    for x in (4,111):
        bar(x,8,9,30,'1d2748')
        bar(x+1,8,7,29,'424f78')
        bar(x+1,10,1,24,'65719a')
        bar(x+3,18,3,9,'20213d')
        for y in [12,32]:
            pin(x+4,y)
    bar(3,7,118,1,'d69c69')
    bar(5,7,114,1,'ffe498' if i==3 else 'ffcd7c')
    # Borda lateral fina. O último pixel dourado é aplicado por Piso.
    bar(3,36,118,1,'101934')
    bar(3,37,118,2,'a96540')
    bar(3,38,118,1,'ffbc57')
    bar(3,40,118,4,'191934')
    bar(5,41,114,2,'514770')
    for x in range(8,113,14):
        bar(x,41,7,2,'302c51')
    for x in [7,109]:
        bar(x-1,40,10,5,'21172d')
        bar(x,41,8,2,'8c5b53')
        bar(x,41,8,1,'ffc979')
    bar(53,40,18,5,'161631')
    bar(54,41,16,2,'394266')
    for k in range(3):
        bar(55+5*k,41,4,2,'fff9d5' if i==3 else ('ffce77' if k==i else 'a86a40'))
    return img

def save(path):
    sheet=Image.new('RGBA',(620,60))
    for n in range(5):
        pic=frame(n)
        if n<4:
            assert all(pic.getpixel((x,y))[3]==255 for y in range(6,40) for x in range(2,122))
            assert pic.getbbox()==(2,6,122,51)
        sheet.paste(pic,(124*n,0))
    with path.open('xb') as f:sheet.save(f,format='PNG')

if __name__=='__main__':
    save(Path(sys.argv[1]))
