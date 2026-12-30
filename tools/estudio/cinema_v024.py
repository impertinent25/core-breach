"""Blender 5.3 -b --factory-startup -t 3 -P tools/estudio/cinema_v024.py -- <pasta nova> [previa]
Reaproveita leitura das folhas e enquadramento de UV do gerador sonhos.py.
A câmera perspectiva viaja no espaço entre o pátio e os elementos da boca de cena.
"""
import bpy, json, sys, subprocess, math
from pathlib import Path

root = Path(__file__).resolve().parents[2] / "assets"
args = sys.argv[sys.argv.index('--')+1:]
out = Path(args[0]).resolve()
out.mkdir(parents=True, exist_ok=False)
preview = "previa" in args
fx = json.loads((root / "sprites/sprites.json").read_text())
fx["flor_vida"] = dict(cols=8, rows=7, w=66, h=60, ox=32, oy=50)
fx["estrela"] = dict(cols=6, rows=1, w=40, h=36)
N = 180
# Amostrar movimentos contínuos a 30 Hz. O roteiro usa unidades de 1/20 s.
def story(): return (2*f/3 for f in range(N))
def frame(t):return round(1.5*t)
actors = [[[] for _ in range(N)] for _ in range(4)]
camera_path = [[None]*N for _ in range(4)]
bpy.ops.wm.read_factory_settings(use_empty=True)
s = bpy.context.scene
s.render.engine = 'CYCLES'
s.cycles.device = 'CPU'
s.cycles.samples = 1
s.cycles.use_denoising = False
s.cycles.transparent_max_bounces = 32
s.cycles.max_bounces = 0
if hasattr(s.cycles,"min_transparent_bounces"):
    s.cycles.min_transparent_bounces=16
if hasattr(s.cycles,"min_light_bounces"):
    s.cycles.min_light_bounces=0
s.render.use_persistent_data = True
s.render.resolution_x, s.render.resolution_y = 480,270
s.render.resolution_percentage = 100
s.render.dither_intensity = 0
s.render.filter_size = .01
s.render.image_settings.color_mode = 'RGB'
s.render.image_settings.compression=15
s.view_settings.view_transform = 'Standard'
s.render.fps = 30
s.frame_end = N*4
bpy.ops.object.camera_add(location=(240,-135,720))
cam = s.camera = bpy.context.object
cam.data.type = 'PERSP'
cam.data.lens=54
cam.data.clip_end=4000
cam.name='Trilho de câmera'
bpy.context.preferences.edit.keyframe_new_interpolation_type = 'CONSTANT'

def pose(name, depth, movement, face=1):
    path = root / "sprites" / (name+".png")
    if not path.exists() or name=="estrela" or depth==-720:
        path = root / "stage" / (name+".png")
    detail = name in ("isis","flor","loba","flor_vida")
    color = root/"close"/(name+".png") if detail else path
    pic = bpy.data.images.load(str(color),check_existing=True)
    d = fx.get(name, {})
    if path.with_suffix(".json").exists():
        d = json.loads(path.with_suffix(".json").read_text())
    w,h = d.get("w",pic.size[0]),d.get("h",pic.size[1])
    x,y = d.get("ox",w//2),d.get("oy",h//2)
    c,r = d.get("cols",1),d.get("rows",1)
    if detail:
        c,r=pic.size[0]//(2*w),pic.size[1]//(2*h)
        assert c==8 and pic.size[1]==r*2*h
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(-x,y-h,0),(w-x,y-h,0),(w-x,y,0),(-x,y,0)],[],[(0,1,2,3)])
    obj = bpy.data.objects.new(name,mesh)
    collection.objects.link(obj)
    obj.visible_shadow=False
    uv = mesh.uv_layers.new()
    for v,pt in zip(uv.data,[(0,0),(1/c,0),(1/c,1/r),(0,1/r)]):
        v.uv = pt
    mat = bpy.data.materials.new(name)
    mesh.materials.append(mat)

    nodes,links = mat.node_tree.nodes,mat.node_tree.links
    nodes.clear()
    def node(kind,x,y):
        n = nodes.new("ShaderNode"+kind)
        n.location = x,y
        return n
    offset=node("VectorMath",-600,0)
    offset.operation="ADD"
    links.new(node("TexCoord",-800,0).outputs["UV"],offset.inputs[0])
    tex=node("TexImage",-380,0)
    tex.interpolation='Linear' if detail else 'Closest'
    tex.image=pic
    links.new(offset.outputs[0],tex.inputs[0])
    light=node("Emission",-40,0)
    links.new(tex.outputs[0],light.inputs[0])
    mix=node("MixShader",170,0)
    # Limiar binário garante que nem o contorno recebe antialiasing.
    alpha=node("Math",-40,240)
    alpha.operation="GREATER_THAN"
    alpha.inputs[1].default_value=.5
    links.new(tex.outputs[1],alpha.inputs[0])
    links.new(alpha.outputs[0],mix.inputs[0])
    links.new(node("BsdfTransparent",-40,-140).outputs[0],mix.inputs[1])
    links.new(light.outputs[0],mix.inputs[2])
    links.new(mix.outputs[0],node("OutputMaterial",400,0).inputs[0])
    if detail:
        # Emissão premultiplicada + transmissão: bordas suaves sem ruído
        # de transparência estocástica em Cycles com uma só amostra.
        links.new(tex.outputs[1],light.inputs["Strength"])
        inv = node("Math",180,260)
        inv.operation = "SUBTRACT"
        inv.inputs[0].default_value = 1
        links.new(tex.outputs[1],inv.inputs[1])
        tr = node("BsdfTransparent",380,260)
        links.new(inv.outputs[0],tr.inputs[0])
        plus = node("AddShader",630,0)
        links.new(tr.outputs[0],plus.inputs[0])
        links.new(light.outputs[0],plus.inputs[1])
        target = next(a for a in nodes if a.type=="OUTPUT_MATERIAL")
        target.location=(850,0)
        links.new(plus.outputs[0],target.inputs[0])
    if detail or name=='fx_heart':
        obj.hide_render = True  # Pista de atuação separada no jogo.
    start = shot*N+1
    if shot:
        obj.hide_render=True
        obj.keyframe_insert("hide_render",frame=1)
    obj.hide_render=detail or name=='fx_heart'
    obj.keyframe_insert("hide_render",frame=start)
    obj.hide_render=True
    obj.keyframe_insert("hide_render",frame=start+N)
    for f in range(N):
        xx,yy,k,action,idx=movement(f*2/3)
        if action:
            a=d['anims'][action]
            idx=int(idx)%a['n']
            idx=a['seq'][idx] if 'seq' in a else a['start']+idx
        assert 0 <= idx < c*r, (name,idx)
        obj.location=(xx,-yy,depth if not callable(depth) else depth(f*2/3))
        if (detail or name=='fx_heart') and xx>-250:
            X,Y,D=camera_path[shot][f]
            depth_z = obj.location.z
            zoom=480*cam.data.lens/cam.data.sensor_width/(D-depth_z)
            x2,y2=240+(xx-X)*zoom,135+(yy-Y)*zoom
            actors[shot][f].append((depth_z,['coracao' if name=='fx_heart' else name,int(idx),round(x2+((w*.5-x)*zoom*k if name=='fx_heart' else 0),4),round(y2+((h*.5-y)*zoom*k if name=='fx_heart' else 0),4),round(zoom*k*face,5),round(zoom*k,5)]))
        obj.scale=(k*face,k,1)
        obj.keyframe_insert("location",frame=start+f)
        obj.keyframe_insert("scale",frame=start+f)
        val=offset.inputs[1]
        val.default_value=(idx%c/c,(r-1-idx//c)/r,0)
        val.keyframe_insert("default_value",frame=start+f)
    return obj

def ramp(t,a,b):
    u = max(0,min(1,(t-a)/(b-a)))
    return u*u*(3-2*u)


from math import sin, cos, pi, tau
def mix(x,y,t):return x+(y-x)*t
def emit(name,color):
    m=bpy.data.materials.new(name)
    nodes=m.node_tree.nodes
    nodes.clear()
    source=nodes.new('ShaderNodeEmission')
    source.inputs[0].default_value=(*color,1)
    m.node_tree.links.new(source.outputs[0],nodes.new('ShaderNodeOutputMaterial').inputs[0])
    return m

def mesh(label,verts,faces,paints,labels):
    data=bpy.data.meshes.new(label)
    data.from_pydata(verts,[],faces)
    ob=bpy.data.objects.new(label,data)
    collection.objects.link(ob)
    for paint in paints:data.materials.append(paint)
    for poly,k in zip(data.polygons,labels):poly.material_index=k
    if shot:
        ob.hide_render=True
        ob.keyframe_insert('hide_render',frame=1)
    ob.hide_render=False
    ob.keyframe_insert('hide_render',frame=shot*N+1)
    ob.hide_render=True
    ob.keyframe_insert('hide_render',frame=(shot+1)*N+1)
    return ob

# A luz percorre o palco em coordenadas reais. Um único emissor pontual
# evita a alternância estocástica entre luzes nos quadros de pixel art.
source=bpy.data.lights.new("Guia da história","POINT")
source.shadow_soft_size=0
lamp=bpy.data.objects.new("01 Estrela • 02 Fornalha • 03 Lua • 04 Amanhecer",source)
s.collection.objects.link(lamp)
hues=[(1,.63,.24),(1,.24,.09),(.31,.71,1),(1,.61,.31)]
tracks=[[None]*N for _ in range(4)]
def tile(k,color):
    m=bpy.data.materials.new("Porcelana vidrada %02d"%k)
    tree=m.node_tree
    tree.nodes.clear()
    surf=tree.nodes.new("ShaderNodeBsdfPrincipled")
    surf.inputs["Base Color"].default_value=(*[min(.95,.21+x*.46) for x in color],1)
    surf.inputs["Roughness"].default_value=.38+(k%3)*.034
    surf.inputs["Specular IOR Level"].default_value=.28
    surf.inputs["Emission Color"].default_value=(*color,1)
    surf.inputs["Emission Strength"].default_value=.64 if k else .38
    tree.links.new(surf.outputs[0],tree.nodes.new("ShaderNodeOutputMaterial").inputs[0])
    return m

def lighting(t):
    # A trajetória final em pixels permite manter a estrela fora das silhuetas.
    when=frame(t)
    X,Y,D=camera_path[shot][when]
    if shot==0:
        x=391+47*ramp(t,6,45)-19*ramp(t,74,113)
        y=42+54*ramp(t,5,57)-51*ramp(t,60,105)+4*sin(.093*t)
        strength=.68+.23*ramp(t,8,51)+.08*sin(.14*t)
    elif shot==1:
        x=241+12*sin(.15*t)
        y=108+32*ramp(t,45,72)
        strength=.24+.57*ramp(t,48,74)+.11*sin(t*.37)
    elif shot==2:
        x=330+102*sin(.05*t)
        y=56+32*sin(t*.12)
        strength=.41+.22*sin(.13*t)+.48*sin(pi*ramp(t,72,90))
    else:
        x=414+16*sin(t*.07)
        y=39+16*sin(.057*t)
        strength=.66+.18*ramp(t,10,82)
    # Câmera de 54 mm com sensor de 36 mm, projection perspective horizontale.
    z=-225. if shot in (0,3) else -145.
    k=(D-z)/720
    u=X+(x-240)*k
    v=Y+(y-135)*k
    return (u,v,z), k, (x,y,min(strength,1),*hues[shot])

def light_rig():
    for t in story():
        p,k,track=lighting(t)
        i=frame(t)
        tracks[shot][i]=[round(q,5) for q in track]
        lamp.location=(p[0],-p[1],p[2])
        source.energy=track[2]*[635000,236000,515000,755000][shot]
        source.color=hues[shot]
        lamp.keyframe_insert("location",frame=shot*N+1+i)
        for prop in ("energy","color"):
            source.keyframe_insert(prop,frame=shot*N+1+i)
    if shot in (0,3):
        def star(t):
            p,k,_=lighting(t)
            return p[0],p[1],k*(.73+.044*sin(t*.23)),None,int(t*.44)%6
        def halo(t):
            p,k,track=lighting(t)
            r=k*23*track[2]
            return p[0],p[1],p[2]-2,r,r
        pose("estrela",-225,star)
        glow("Ar em volta da estrela",(.11,.045,.007),halo)

def blocker(name,x,y,r,z=0):
    # Volumes de sombra invisíveis à câmera, ligados ao mesmo movimento dos atores.
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=1)
    ob=bpy.context.object
    ob.name="Sombra • "+name
    ob.visible_camera=ob.visible_diffuse=ob.visible_glossy=False
    ob.hide_render=True
    ob.keyframe_insert("hide_render",frame=1)
    ob.hide_render=False
    ob.keyframe_insert("hide_render",frame=shot*N+1)
    ob.hide_render=True
    ob.keyframe_insert("hide_render",frame=shot*N+N+1)
    for t in story():
        size=max(1,r(t))
        ob.location=(x(t),-y(t)+size*.89,z)
        ob.scale=(size*.76,size,size*.6)
        for field in ("location","scale"):
            ob.keyframe_insert(field,frame=shot*N+frame(t)+1)

def patio(warm):
    # Ladrilhos em perspectiva, com banho de luar e luz quente ao amanhecer.
    colors=[(.082,.035,.13),(.83,.275,.21)] if warm else [(.02,.006,.044),(.19,.122,.35)]
    paints=[tile(k,[mix(a,b,k/12) for a,b in zip(*colors)]) for k in range(13)]
    verts=[];faces=[];layers=[]
    for j in range(18):
        z=-420+j*48
        for i in range(-16,16):
            x=240+i*44+(j%2)*22
            layer=int(2+8*max(0,1-((x-226)/337)**2-((z+50)/420)**2)+((j*7+i*3)%3))
            for a,b,c,d,k in [(0,0,44,48,0),(1,1,43,47,layer),(1,1,43,3,min(12,layer+2))]:
                s=len(verts)
                verts.extend([(x+a,-206,z+b),(x+a,-206,z+d),(x+c,-206,z+d),(x+c,-206,z+b)])
                if b==1:
                    for pt in range(s,s+4):verts[pt]=(verts[pt][0],-205.9 if d>3 else -205.8,verts[pt][2])
                faces.append((s,s+1,s+2,s+3))
                layers.append(k)
    mesh('Calçada do parque',verts,faces,paints,layers)

def glow(label,color,place,dark=False):
    m=bpy.data.materials.new(label)
    nodes=m.node_tree.nodes
    link=m.node_tree.links.new
    nodes.clear()
    def node(kind,x,y):
        n=nodes.new('ShaderNode'+kind)
        n.location=(x,y)
        return n
    vec=node('VectorMath',-400,0)
    vec.operation='DISTANCE'
    vec.inputs[1].default_value=(.5,.5,0)
    link(node('TexCoord',-600,0).outputs['UV'],vec.inputs[0])
    fall=node('MapRange',-200,0)
    fall.inputs[2].default_value=.5
    fall.inputs[3].default_value=1.
    fall.inputs[4].default_value=0.
    fall.interpolation_type='SMOOTHSTEP'
    link(vec.outputs[1],fall.inputs[0])
    surf=node('BsdfTransparent',10,200)
    light=node('Emission',10,-180)
    light.inputs[0].default_value=(*color,1)
    mixnode=node('MixShader' if dark else 'AddShader',240,0)
    if dark:
        link(fall.outputs[0],mixnode.inputs[0])
    else:
        link(fall.outputs[0],light.inputs[1])
    link(surf.outputs[0],mixnode.inputs[int(dark)])
    link(light.outputs[0],mixnode.inputs[int(dark)+1])
    link(mixnode.outputs[0],node('OutputMaterial',480,0).inputs[0])
    ob=mesh(label,[(-1,-1,0),(1,-1,0),(1,1,0),(-1,1,0)],[(0,1,2,3)],[m],[0])
    ob.visible_shadow=False
    uv=ob.data.uv_layers.new()
    for v,pt in zip(uv.data,[(0,0),(1,0),(1,1),(0,1)]):v.uv=pt
    if dark:
        sh=node('MapRange',20,380)
        sh.inputs[3].default_value=1.
        sh.inputs[4].default_value=.17
        link(fall.outputs[0],sh.inputs[0])
        link(sh.outputs[0],surf.inputs[0])
        link(surf.outputs[0],next(q for q in nodes if q.type=='OUTPUT_MATERIAL').inputs[0])
    for t in story():
        x,y,z,rx,ry=place(t)
        ob.location=(x,-y,z)
        ob.scale=(rx,ry,1)
        for prop in ('location','scale'): ob.keyframe_insert(prop,frame=shot*N+frame(t)+1)
    return ob

def contact(x,r,z=0):
    glow('Sombra de contato',(.016,.005,.029),lambda t:(x(t),201,z-2,r(t),7),True)

def track(t,X,Y,D):
    camera_path[shot][frame(t)] = X,Y,D
    cam.location=(X,-Y,D)
    cam.keyframe_insert('location',frame=shot*N+frame(t)+1)

def scene(i,label,bg,x):
    global collection,shot
    collection=bpy.data.collections.new(label)
    s.collection.children.link(collection)
    shot=i
    s.timeline_markers.new(label,frame=shot*N+1)
    pose(bg,-720,lambda t:(x,126,2.46,None,0))
    patio(i==3)
    if i==2:
        glow('Mel na caldeira',(.075,.025,.006),lambda t:(235,130,-33,200+40*sin(t*.1),170))
    else:
        daylight=i==3
        glow('Horizonte',(.12,.038,.008) if daylight else (.014,.023,.096),lambda t:(205,62,-84,224,145))
    for j in range(7):
        # Cintilações de passagem, em profundidades e cadências diferentes.
        pose('estrela',-38-j*16,lambda t:(10+j*74+15*sin(.064*t+j),108+68*cos(2*j+t*.052),.17+.12*sin(j+t*.094),None,int(t*.38+j)%6))
    for side in (-1,1):
        for j in range(3):
            x0=240+side*(122+j*18)
            glow('Lâmpada de boca de cena',(.12,.051,.017) if i!=1 else (.14,.008,.018),lambda t:(x0+5*sin(.055*t+j),55-12*j+8*sin(side*.035*t+j),265+j*16,12+j*2,12+j*2))

scene(0,'01 • Um pedido à estrela','noite',208)
for t in story():
    if t<34:track(t,199+.89*t,111+16*ramp(t,0,32),720-t*1.7)
    elif t<78:track(t,247+17*ramp(t,34,62)-28*ramp(t,64,77),154-12*ramp(t,53,73),480+57*ramp(t,50,77))
    else:track(t,226+21*ramp(t,78,119),126,603+t*.68)
def bounce(t):return 38*sin(pi*ramp(t,70,93))
def wake(t):return 303-19*ramp(t,70,92)
pose('isis',0,lambda t:(157+7*ramp(t,14,23),202,1.88,'idle' if t<14 or t>78 else 'squat',int(t*.43) if t<14 or t>78 else int(t>18)))
pose('flor_vida',1,lambda t:(303 if t<70 else -1000,202,2.85,None,40+int(t*.21)%8 if t<51 else min(7,(t-51)//2)),-1)
pose('flor',2,lambda t:(wake(t) if t>=70 else -800,202-bounce(t),2.85,'happy' if t<95 else 'howl',int(t*.38)),-1)
contact(lambda t:157,lambda t:48)
contact(wake,lambda t:64-bounce(t)*.44,1)
blocker("Isis",lambda t:163,lambda t:202,lambda t:40)
blocker("Flor",wake,lambda t:202-bounce(t),lambda t:32)
light_rig()

scene(1,'02 • O despertar da máquina','noite',-120)
for t in story():
    if t<43:track(t,206+64*ramp(t,-5,50),119+19*ramp(t,0,36),690)
    elif t<82:track(t,244,151-53*ramp(t,43,72),583-42*ramp(t,51,79))
    else:track(t,240+8*sin(.072*t),116+6*ramp(t,82,119),693+26*ramp(t,82,119))
def machine(t):return 425-226*ramp(t,38,70)+3*sin(.21*t)
pose('coracao',-11,lambda t:(240,machine(t),1,'sleep' if t<69 else ('attack' if t<83 else 'open'),0))
for j,who in enumerate(('manivela','barao','canudo','reflexo')):
    def arrival(t):
        a=t-[0,13,6,19][j]
        x=(76,397,166,322)[j]+(19 if j%2 else -19)*ramp(t,54,84)
        y=202-254*(1-ramp(a,-2,12))-16*sin(pi*ramp(a,12,19))
        return x,y
    pose(who,3+j,lambda t:(*arrival(t),1.1,'walk' if t<32 else ('windup' if t<55 or t>81 else 'idle'),int(t*.54)),1 if j%2==0 else -1)
    blocker(who,lambda t:arrival(t)[0],lambda t:arrival(t)[1],lambda t:29)
    contact(lambda t:arrival(t)[0],lambda t:31,3+j)
for i in [-1,1]:
    glow('A máquina acende',(.12,.014,.002),lambda t:(240+35*i,machine(t)-101,0,1+30*ramp(t,68,76),1+30*ramp(t,68,76)))

light_rig()
scene(2,'03 • Juntas somos gigantes','coracao',235)
for t in story():
    if t<35:track(t,155+92*ramp(t,-3,47),143,528+70*ramp(t,10,35))
    elif t<87:track(t,218+36*ramp(t,36,84),134-10*ramp(t,45,78),686+23*ramp(t,38,84))
    else:track(t,260+20*ramp(t,86,119),145-7*ramp(t,90,116),605+48*ramp(t,87,119))
def grow(t):
    return 1.48+sum(.67*ramp(t,t0,t0+10) for t0 in (16,30,44))
# O segundo passe separa os dois personagens na montagem a partir da célula 64.
def run(t):
    return 100+69*ramp(t,38,57)+(79*ramp(t,61,82) if t<64 else 96*ramp(t,61,83))
def leap(t):
    if t<64:return 100*sin(ramp(t,60,82)*2.025)
    return 99*sin(ramp(t,60,85)*2.54)+2*sin(.39*t)*ramp(t,85,94)
pose('flor',1,lambda t:(268+25*ramp(t,71,84),203,grow(t),'happy' if t<35 else 'howl',int(t*.48)))
pose('isis',lambda t:12 if t<64 else -3,lambda t:(run(t),202-leap(t)+29*ramp(t,80,86),1.4+.43*ramp(t,79,86),'idle' if t<38 or t>=84 else ('walk' if t<57 else ('squat' if t<62 or t>=84 else 'jump')),int(t*.42) if t>=84 else (min(4,(t-62)//4) if t>=62 else int(t*.66))))
contact(lambda t:268+25*ramp(t,71,84),lambda t:28+grow(t)*13,1)
contact(lambda t:run(t),lambda t:28*(1-ramp(t,57,75)),12)
for i in range(8):
    def orbit(t):
        a=i*pi/4+t*.113
        r=1-ramp(t,12+i*5,22+i*5)
        return (268+156*cos(a)*r if r else -970,142+59*sin(a)*r-28*ramp(t,10,58),1.65+.4*sin(a),None,i%4)
    pose('frutas',lambda t:-35+30*sin(i*pi/4+t*.113),orbit)
glow('Clarão de transformação',(.155,.076,.038),lambda t:(264,105,-4,1+193*sin(pi*ramp(t,76,89)),1+163*sin(pi*ramp(t,76,89))))

blocker("Flor gigante",lambda t:268+25*ramp(t,71,84),lambda t:203,lambda t:grow(t)*13)
light_rig()
scene(3,'04 • Você ficou','amanhecer',603)
for t in story():
    if t<45:track(t,204+t*.97,121,720-79*ramp(t,0,45))
    elif t<96:track(t,229-8*ramp(t,45,91),148-6*ramp(t,55,92),532-30*ramp(t,45,93))
    else:track(t,224-16*ramp(t,96,119),124,646+57*ramp(t,96,119))
def girl(t):return 72+115*ramp(t,0,41)
def pup(t):return 370-90*ramp(t,4,42)-15*ramp(t,43,62)
pose('isis',2,lambda t:(girl(t),202,1.95,'walk' if t<36 else ('squat' if t<100 else 'idle'),int(.58*t) if t<36 or t>=100 else int(t>39)))
pose('flor',3,lambda t:(pup(t) if t<43 else -970,203,2.92,'walk',int(t*.72)),-1)
pose('flor_vida',5,lambda t:(pup(t) if t>=43 else -970,202-11*(ramp(t,43,65)-ramp(t,92,100)),2.92,None,48+min(7,(t-43)//3) if t<99 else 8+int(t*.51)%8),-1)
contact(girl,lambda t:46)
contact(pup,lambda t:62,3)
def heart(t):return (211+4*sin(t*.18) if 54<=t<=98 else -990,88-20*ramp(t,55,100))
pose('fx_heart',7,lambda t:(*heart(t),1.87+.22*sin(t*.34),None,(t//7)%2))
glow('Bate coração',(.12,.022,.04),lambda t:(*heart(t),9,34,34))
blocker("Despedida",girl,lambda t:202,lambda t:38)
blocker("Abraço",pup,lambda t:203,lambda t:36)
light_rig()
glow('Primeiro raio',(.065,.023,.01),lambda t:(53,73,80,161+28*sin(t*.08),141))

# As cartas de cor e gotas de brilho só chegam à câmera. Reflexos e
# sombras da luz física permanecem, sem ruído de amostragem de emissores.
for ob in bpy.data.objects:
    if ob.type=="MESH":
        ob.visible_glossy=False
        ob.visible_diffuse=False
        ob.visible_transmission=False
for m in bpy.data.materials:
    if hasattr(m.cycles,"emission_sampling"): m.cycles.emission_sampling="NONE"
(out/"luzes.json").write_text(json.dumps(tracks,separators=(",",":")),encoding="utf8")
plans=[[[rec for z,rec in sorted(track,key=lambda v:v[0])] for track in film] for film in actors]
(out/'planos.json').write_text(json.dumps(plans,separators=(',',':')),encoding='utf8')
s.frame_set(1)
s.render.filepath=str(out/'####.png')
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Sonhos_v024.blend'))
if preview:
    for i in range(4):
        for f in (3,36,60,70,71,72,72.67,73.33,74,75,76,77,79,84,91,115):
            frame=i*N+round(1.5*f)+1
            s.frame_set(frame)
            s.render.filepath=str(out/f"{frame:04d}.png")
            bpy.ops.render.render(write_still=True)
else:
    bpy.ops.render.render(animation=True)
    for i in range(4):
        for k,n in enumerate((64,64,52)):
            subprocess.run(['ffmpeg','-v','error','-threads','2','-start_number',str(1+i*N+64*k),'-i',str(out/'%04d.png'),
                '-vf',f'tile=8x8:nb_frames={n}','-frames:v','1',str(out/f'filme_{i}_{k}.png')],check=True)
