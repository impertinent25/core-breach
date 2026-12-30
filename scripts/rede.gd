extends RefCounted
## A rede da Ponte acolhe a queda sem mexer na vida ou promover o próximo vão.
## O ponto salvo é local ao pano, inclusive quando o varal se mexe.
const SURFACE_Z := 17.0
const DEPTH := 23.0
const WATER := -15.0
var anchor: Dictionary = {}
var offset := 0.0
var origin := Vector3.ZERO
var elapsed := 0.0
var duration := 0.0

static func fit(surface: Dictionary) -> void:
	# A face útil ocupa as linhas 14 a 56 do recorte de 80, a meia escala.
	surface.z = SURFACE_Z
	surface.d = DEPTH

func _target() -> Vector3:
	return Vector3(anchor.x + offset, anchor.z + anchor.d * .5, anchor.top)

func observe(g, p: Player) -> void:
	if duration > 0.0:
		return
	if p.plat != null and p.plat.on and p.height <= 0.0 and p.ground >= 0.0:
		anchor = p.plat
		# Na margem, volte a uma passada da borda. No lençol, volte ao centro.
		offset = anchor.w * .5 if anchor.top > 0.0 else clampf(p.world_x-anchor.x,20.0,anchor.w-20.0)
		return
	if p.plat != null or p.ground >= 0.0:
		return
	if p.state in [Actor.State.WALK, Actor.State.IDLE] and p.dodge_t <= 0.0:
		p.set_state(Actor.State.JUMP,"jump")
		p.squat_t = 0.0
		p.jump_cut = true
		p.air_used = false
	if p.ground+p.height >= WATER or p.vy > 0.0 or anchor.is_empty():
		return
	origin = Vector3(p.world_x,p.world_z,p.ground+p.height)
	elapsed = 0.0
	duration = .51 + absf(_target().x-origin.x)/250.0
	p.vel = Vector2.ZERO
	p.vy = 0.0
	p.dodge_t = 0.0
	p.buf = ""
	g.cancel_strong()
	p.set_state(Actor.State.JUMP,"jump")
	g.audio.sfx("pouso")
	g._strip("fx_ring",p.world_x,p.feet_y()-p.height-3,p.z_index+1,17.0)

func returning(p: Player, dt: float) -> bool:
	if duration <= 0.0:
		return false
	elapsed += dt
	var u := clampf(elapsed / duration,0.,1.)
	var dest := _target()
	var at := origin.lerp(dest,smoothstep(0.,1.,u))
	at.z += 4.0*u*(1.0-u)*33.0
	p.world_x = at.x
	p.world_z = at.y
	p.height = at.z-p.ground
	p.hold_frame(1 if u < .48 else 3)
	if u >= 1.0:
		duration = 0.0
		p.plat = anchor
		p.ground = dest.z
		p.height = 0.0
		p.air_used = false
		p.air_jumped = false
		p.set_state(Actor.State.IDLE,"idle")
	return true
