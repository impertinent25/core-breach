"""Gera as prévias e confere as emendas das músicas em Ogg Vorbis."""
from mix import *
proof=out.parents[2]/"provas_v005"
def decode(p):
    return np.frombuffer(subprocess.check_output(["ffmpeg","-v","error","-i",str(p),"-ar",str(sr),"-ac","2","-f","f32le","-"]),"<f4").reshape(-1,2)
def export(k,x):
    p=proof/(k+".wav")
    write(p,x)
    mp3=proof/(k+".mp3")
    subprocess.run(["ffmpeg","-v","error","-n","-i",str(p),"-codec:a","libmp3lame","-q:a","2",str(mp3)],check=True)
    enc=decode(mp3)
    assert abs(len(enc)-len(x))<1500 and abs(enc).max()<1
    print(k,len(x)/sr,float(db(abs(enc).max())))
def music():
    result=[]
    seams=[]
    for k,start,span in [("menu",0,7),("parque",.0,7),("calda",2,5.5),("espelhos",1.3,5.8),("achados",21,6.3),("trem",9,6),("torre",23,6),("chefe",0,7),("vitoria",0,4.77)]:
        song=decode(proof/"Chefe.ogg" if k=="chefe" else out/(k+".ogg"))
        p=float(db(abs(song).max()))
        delta=abs(song[-1]-song[0]).max()
        print(k,round(len(song)/sr,3),round(p,2),round(float(delta),4),flush=True)
        assert p < -0.5
        if k!="vitoria":
            seams.append(np.vstack((song[-sr:],song[:sr])))
        x=song[int(start*sr):int((start+span)*sr)].copy()
        n=int(.52*sr)
        x[:n]*=np.linspace(0,1,n)[:,None] if k!="vitoria" else 1
        x[-n:]*=np.linspace(1,0,n)[:,None]
        if result:
            result[-1][-n:]+=x[:n]
            x=x[n:]
        result.append(x)
    export("Trilha",np.vstack(result))
    write(base/"qa"/"emendas.wav",np.vstack(seams))
def fx():
    result=[]
    for k in "menu pega pulo pouso vento soco vento_forte batida marreta final escudo mordida bolha fruta moeda estrela magia magia_forte energia cura".split():
        x=decode(out/(k+".wav"))
        assert abs(x).max()<.86
        result.extend([x,np.zeros((round(.21*sr),2))])
    export("Efeitos",np.vstack(result)*.96)
if __name__=="__main__":
    fx()
    music()
