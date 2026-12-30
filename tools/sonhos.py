"""Blender 5.3 -b -t 3 -P tools/sonhos.py -- <pasta nova> [previa]
Cenas com animação em recortes, ortográfica, UV discreto e paleta sRGB.
A montagem FFmpeg usa apenas os quadros renderizados. Nenhum áudio.
"""
import bpy, json, sys, subprocess, math
from pathlib import Path

root = Path(__file__).resolve().parents[1] / "assets"
args = sys.argv[sys.argv.index('--')+1:]
out = Path(args[0]).resolve()
out.mkdir(parents=True, exist_ok=False)
preview = "previa" in args
fx = json.loads((root / "sprites/sprites.json").read_text())
fx["flor_vida"] = dict(cols=8, rows=7, w=66, h=60, ox=32, oy=50)
fx["estrela"] = dict(cols=6, rows=1, w=40, h=36)
N = 48
bpy.ops.wm.read_factory_settings(use_empty=True)
s = bpy.context.scene
s.render.engine = 'CYCLES'
s.cycles.device = 'CPU'
s.cycles.samples = 1
s.cycles.use_denoising = False
s.cycles.transparent_max_bounces = 32
s.cycles.max_bounces = 0
s.render.use_persistent_data = True
s.render.resolution_x, s.render.resolution_y = 480,270
s.render.resolution_percentage = 100
s.render.dither_intensity = 0
s.render.filter_size = .01
s.render.image_settings.color_mode = 'RGB'
s.view_settings.view_transform = 'Standard'
s.render.fps = 8
s.frame_end = N*4
bpy.ops.object.camera_add(location=(240,-135,100))
cam = s.camera = bpy.context.object
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 480
cam.data.clip_end = 500
bpy.context.preferences.edit.keyframe_new_interpolation_type = 'CONSTANT'

def pose(name, depth, movement, face=1):
    path = root / "sprites" / (name+".png")
    if not path.exists() or name=="estrela" or depth==0:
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
    uv = mesh.uv_layers.new()
    for v,pt in zip(uv.data,[(0,0),(1/c,0),(1/c,1/r),(0,1/r)]):
        v.uv = pt
    mat = bpy.data.materials.new(name)
    mesh.materials.append(mat)
    mat.use_nodes = True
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
    start = shot*N+1
    if shot:
        obj.hide_render=True
        obj.keyframe_insert("hide_render",frame=1)
    obj.hide_render=False
    obj.keyframe_insert("hide_render",frame=start)
    obj.hide_render=True
    obj.keyframe_insert("hide_render",frame=start+N)
    for f in range(N):
        xx,yy,k,action,idx=movement(f)
        if action:
            a=d['anims'][action]
            idx=int(idx)%a['n']
            idx=a['seq'][idx] if 'seq' in a else a['start']+idx
        assert 0 <= idx < c*r, (name,idx)
        obj.location=(round(xx),-round(yy),depth)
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

def scene(i,label,bg,x,pan):
    global collection,shot
    collection=bpy.data.collections.new(label)
    s.collection.children.link(collection)
    shot=i
    s.timeline_markers.new(label,frame=shot*N+1)
    pose(bg,0,lambda t:(x+pan*ramp(t,0,47),135,1,None,0))

scene(0,"01 • A estrela e a pelúcia","noite",323,-32)
pose("isis",3,lambda t:(168,211,2,"squat" if t<23 else "idle",1 if t<23 else t))
pose("flor_vida",4,lambda t:(300,210,3,None,40+t//2 if t<16 else t%8) if t<24 else (-600,0,1,None,0),-1)
pose("flor",5,lambda t:(300 if t>=24 else -600,210-22*math.sin(math.pi*ramp(t,24,33)),3,"happy" if t<34 else "howl",t),-1)
pose("estrela",6,lambda t:(316-28*ramp(t,0,19)+67*ramp(t,19,38),32+95*ramp(t,0,19)-84*ramp(t,19,38),1,None,t%6))

scene(1,"02 • Os quatro capangas","noite",78,-42)
pose("coracao",1,lambda t:(240,422-210*ramp(t,17,32),1,"sleep" if t<30 else "attack",t))
for j,who in enumerate(("manivela","barao","canudo","reflexo")):
    def entrance(t):
        a=t-j*5
        x=(54,423,160,319)[j]
        return (x,212-340*(1-ramp(a,0,8))-16*math.sin(math.pi*ramp(a,8,12)),1,
                "walk" if a<8 else ("windup" if 12<a<20 else "idle"),a)
    pose(who,3+j,entrance,1 if j%2==0 else -1)

scene(2,"03 • A força das frutas","coracao",236,-38)
pose("flor",3,lambda t:(242 if t<31 else -800,218,1+(t>=11)+(t>=19),"happy" if t<11 else "howl",t))
for i in range(8):
    def orbit(t):
        a=i*.785+t*.21
        radius=1-ramp(t,6+i*3,11+i*3)
        return (242+176*math.cos(a)*radius if radius else -700,143+66*math.sin(a)*radius,2,None,i%4)
    pose("frutas",4+i,orbit)
pose("isis",13,lambda t:(68+152*ramp(t,21,31) if t<31 else -800,213-114*math.sin(2.1*ramp(t,21,31)),1,
                       "idle" if t<19 else ("squat" if t<22 else "jump"),max(0,(t-22)//2)))
pose("loba",14,lambda t:(244 if t>=31 else -800,218,1,"howl" if 34<=t<=36 else ("happy" if 37<=t<=44 else "idle"),t))

scene(3,"04 • Até amanhã","amanhecer",310,-42)
pose("estrela",1,lambda t:(423-42*ramp(t,0,47),38+5*math.sin(t/3),1,None,t%6))
pose("isis",3,lambda t:(81+106*ramp(t,0,16),213,2,"walk" if t<15 else ("squat" if t<40 else "idle"),t if t<15 else 1))
pose("flor",4,lambda t:(396-119*ramp(t,0,16) if t<16 else -700,214,3,"walk",t),-1)
pose("flor_vida",5,lambda t:(277-12*ramp(t,16,23) if t>=16 else -700,213-10*ramp(t,16,23)+10*ramp(t,36,40),3,None,48+min(7,max(0,(t-16)//2)) if t<40 else 8+t%8),-1)
pose("fx_heart",6,lambda t:(205 if 19<=t<=39 else -700,100-44*ramp(t,20,39),2,None,t//4%2))

s.frame_set(1)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(out/"Sonhos.blend"))
if preview:
    for frame in (6,28,46,65,90,107,124,136,154,173,188):
        s.frame_set(frame)
        s.render.filepath=str(out/f"{frame:04d}.png")
        bpy.ops.render.render(write_still=True)
else:
    s.render.filepath=str(out/"####.png")
    bpy.ops.render.render(animation=True)
    for i in range(4):
        subprocess.run(["ffmpeg","-v","error","-start_number",str(1+i*N),"-i",str(out/"%04d.png"),
                        "-vf","tile=8x6","-frames:v","1",str(out/f"sonho_{i}.png")],check=True)
