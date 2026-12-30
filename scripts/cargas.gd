extends RefCounted
## A mão livre usa o conjunto inicial soco/martelo. As únicas armas da mochila
## são o lápis e a pistola. Brinquedos consumíveis continuam no botão próprio.
const FULL := 1.0
const MINIMUM := 0.23
# Uma única janela de impacto por soltura. O alcance usa unidades da arena.
const DATA := {
	"martelo": {"name":"ABALO ESTELAR", "anim":"s1", "pose":3, "from":4, "to":6,
		"reach":74, "top":48, "z_tol":22, "dmg":14, "knock":176, "lift":200, "kill":"flat"},
	"patas": {"name":"GARRAS DE COMETA", "anim":"pt_f1", "pose":1, "from":2, "to":5,
		"reach":46, "top":82, "z_tol":16, "dmg":15, "knock":46, "lift":310, "step":170, "swing":"vento"},
	"sombrinha": {"name":"ESCUDO DA NOITE", "anim":"sb_f1", "pose":1, "from":2, "to":6,
		"reach":74, "top":66, "z_tol":26, "dmg":12, "knock":290, "lift":80, "shield":true, "swing":"escudo", "kill":"balloon"},
	"foice": {"name":"LUA CHEIA", "anim":"fc_f3", "pose":1, "from":2, "to":14,
		"reach":76, "around":true, "z_tol":24, "dmg":13, "knock":156, "lift":160, "sound":"corte", "kill":"splat"},
	"corda": {"name":"LAÇO FANTASMA", "anim":"cd_f1", "pose":2, "from":3, "to":6,
		"reach":115, "top":50, "z_tol":18, "dmg":12, "knock":0, "lift":0, "pull":26, "stun":1.2, "sound":"batida"},
	"varinha": {"name":"SUPERNOVA DE ABÓBORA", "anim":"vr_f1", "pose":2, "from":4, "to":6,
		"reach":125, "top":78, "z_tol":23, "dmg":12, "knock":75, "lift":245, "swing":"magia_forte", "sound":"final", "kill":"balloon"},
	"guitarra": {"name":"TROVÃO DE OSSOS", "anim":"gt_f4", "pose":3, "from":5, "to":8,
		"reach":94, "around":true, "z_tol":27, "dmg":13, "knock":255, "lift":105, "sound":"final", "kill":"dance"},
	"lapis": {"name":"TRAÇO DE FOGO", "anim":"p3", "pose":2, "from":3, "to":5,
		"reach":90, "top":72, "z_tol":14, "dmg":16, "knock":170, "lift":150, "step":70, "swing":"lapis_forte", "sound":"corte"},
	"agua": {"name":"JATO DE PRESSÃO", "anim":"w1", "pose":0, "from":1, "to":3,
		"reach":154, "top":38, "z_tol":12, "dmg":13, "knock":300, "lift":65, "swing":"agua_forte", "sound":"batida", "kill":"bubble"},
	"flor": {"name":"PRESA DE COMETA", "anim":"pounce", "pose":1, "from":2, "to":6,
		"reach":42, "top":42, "z_tol":17, "dmg":14, "knock":215, "lift":185, "step":225, "swing":"latido", "sound":"mordida"},
	"loba": {"name":"UIVO DA AURORA", "anim":"howl", "pose":1, "from":2, "to":4,
		"reach":108, "around":true, "z_tol":32, "dmg":20, "knock":265, "lift":220, "swing":"latido", "sound":"final", "kill":"flat"}
}

static func strike(kind: String,power: float) -> Dictionary:
	var m: Dictionary = DATA[kind].duplicate()
	m["charged"] = kind
	m["power"] = power
	m["dmg"] = roundi(lerpf(float(m.dmg)*0.38,float(m.dmg),power))
	m["reach"] = roundf(float(m.reach)*lerpf(0.8,1.0,power))
	m["tall"] = float(m.get("top",52))+2
	m["heavy"] = true
	m["cancel"] = 999
	m["next"] = {}
	m["step"] = float(m.get("step",0))*lerpf(0.6,1.0,power)
	m["swing"] = m.get("swing","vento_forte")
	m["sound"] = m.get("sound","marreta")
	return m
