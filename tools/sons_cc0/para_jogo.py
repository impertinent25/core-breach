"""Rodada 2 -> arquivos com os nomes do jogo (32 kHz mono), no volume do som que cada um substitui.
uso: para_jogo.py pasta_separados pasta_audio_do_jogo pasta_saida"""
import sys,os,glob,wave,json
import numpy as np
from fractions import Fraction
from scipy.signal import resample_poly,butter,sosfiltfilt
S,J,O=sys.argv[1:4]; os.makedirs(O,exist_ok=True); SR=32000
def rd(p):
    with wave.open(p) as w: return np.frombuffer(w.readframes(w.getnframes()),"<i2")/32768,w.getframerate()
def nivel(x):
    h=sosfiltfilt(butter(2,200,'high',fs=SR,output='sos'),x)*.8+x*.2; w=int(.05*SR); return np.sqrt(np.convolve(h**2,np.ones(w)/w,'same').max())
M=[]
def por(nome,lista,troca=None,tom=1.,uso=""):
    ref=sorted(glob.glob(f"{J}/{troca}.wav")+glob.glob(f"{J}/{troca}[0-9].wav")) if troca else []; assert ref or not troca,troca
    alvo=np.median([nivel(rd(f)[0]) for f in ref]) if ref else 0.08
    for i,a in enumerate(lista):
        x,sr=rd(f"{S}/{a}.wav"); f=Fraction(SR/sr/tom).limit_denominator(400); y=resample_poly(x,f.numerator,f.denominator)
        y=y*min(alvo/nivel(y),.5/np.abs(y).max()); n=f"{nome}{i+1}" if len(lista)>1 else nome
        with wave.open(f"{O}/{n}.wav","wb") as w: w.setparams((1,2,SR,0,"NONE","")); w.writeframes((y*32767).astype("<i2").tobytes())
    M.append((nome,len(lista),", ".join(lista),"substitui" if troca==nome else "nome novo",uso))
z={"bocejo":("25_1","25_3","26_1","25_4",.95),"bolinha":("26_4","27_2","27_1","26_3",1.12),"algodao":("25_2","26_1","25_4","27_3",1.05),"rodinha":("27_1","27_3","27_2","26_2",1.08),
"gelado":("25_3","26_2","26_3","25_1",.88),"pirulito":("26_1","25_2","27_3","25_4",1.18),"pipoca":("27_3","27_1","26_4","27_2",1.22),"chiclete":("26_3","26_2","25_3","26_4",.82)}
for t,(a,b,c,d,r) in z.items(): por(f"b_{t}_ataque",[a,b],f"b_{t}_ataque",r,"zumbi ataca"); por(f"b_{t}_derrota",[c,d],f"b_{t}_derrota",r,"zumbi derrotado")
por("b_morcegoma_ataque",["29_3","30_1"],"b_morcegoma_ataque",1,"Morcegoma ataca"); por("b_morcegoma_derrota",["28_1","28_3"],"b_morcegoma_derrota",1,"Morcegoma cai esvaziando")
por("morcegoma_asa",["29_1","29_2"],None,1,"bater de asas, baixo e com intervalo, não em laço"); por("morcegoma_guincho",["28_2","30_2","30_3"],None,1,"aviso antes do mergulho")
v={"manivela":("36_1","36_3","35_3",1),"canudo":("34_1","34_2","34_3",1.06),"reflexo":("36_2","34_3","36_1",1.1),"barao":("35_1","35_2","35_3",.92)}
for t,(a,b,c,r) in v.items(): por(f"b_{t}_ataque",[a,b],f"b_{t}_ataque",r,"chefe ataca ou muda de fase"); por(f"b_{t}_derrota",[c,a],f"b_{t}_derrota",r*.85,"chefe derrotado")
por("latido",["31_1","31_2","31_3","31_4"],"latido",1,"Maria Flor late"); por("mordida",["32_1","32_2","32_3"],"mordida",1,"Maria Flor morde"); por("uivo",["33_1","33_2","33_3"],"uivo",1,"Uivo da Lua")
por("soco",["37_1","37_2","37_3"],"soco",1,"golpe médio"); por("chute",["38_1","38_2","38_4"],"chute",1,"chute"); por("marreta",["37_4","38_3"],"marreta",1,"golpe forte"); por("final",["39_1","39_2","39_3"],"final",1,"fim de combo; o final3 tem apito de queda")
por("lapis",["40_1","40_2","40_3"],"corte",1,"bastão: p1, p2"); por("lapis_forte",["41_1","41_2","41_3"],"marreta",1,"bastão: p3, de cima"); por("lapis_giro",["42_1","42_2","42_3"],"final",1,"bastão: p4, giro")
por("esguicho",["44_1","44_2","44_3"],"esguicho",1,"pistola: w1, w2"); por("agua_forte",["45_1","45_2","45_3"],"esguicho",1,"pistola: w3, para cima"); por("bolha",["43_1","43_2","43_3","43_4"],"bolha",1,"bolhas e acertos de água")
por("sp_isis",["46_1","46_2"],"explosao",1,"especial das frutas"); por("sp_lapis",["47_1","47_2"],"explosao",1,"especial Rabisco Gigante"); por("sp_agua",["48_1","48_2"],"explosao",1,"especial Tsunami de Bolso")
usados={a for m in M for a in m[2].split(", ")}; todos={os.path.basename(p)[:-4] for p in glob.glob(S+"/*.wav")}; print("sem uso:",todos-usados)
L=["# Sons da rodada 2 para o jogo","","Opções 25 a 48 aprovadas. WAV mono 32 kHz, já com os nomes do jogo e nivelados pelo som que substituem (pico até -6 dB). Os zumbis e chefes usam as mesmas gravações com tom diferente por personagem. Originais em `../separados/`, origem e licença em `../licencas-25-a-48.md` (tudo CC0 ou criado por código).","","Ao trocar, atualizar as quantidades em `sons.json` (já prontas em `sons-novos.json`) e apagar variações antigas que sobrarem. `uivo` virou grupo de 3.","","| Nome | Variações | Vem de | Situação | Uso sugerido |","|---|---|---|---|---|"]+["| "+" | ".join(map(str,m))+" |" for m in M]
open(O+"/LEIA.md","w").write("\n".join(L)+"\n"); json.dump({m[0]:m[1] for m in M if m[1]>1},open(O+"/sons-novos.json","w"),indent=1)
ys=[(p,*rd(p)) for p in glob.glob(O+"/*.wav")]; print(len(ys),"arquivos; pico max",round(20*np.log10(max(np.abs(y).max() for _,y,_ in ys)),1),"dB; mais longo",round(max(len(y)/SR for _,y,_ in ys),2),"s; taxas",{r for *_,r in ys})
