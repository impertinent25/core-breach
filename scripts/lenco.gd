extends RefCounted
## Gerado nas poses da Flor em tools/flor/lenco_v024.py.
const TONES := [Color.WHITE,Color("ff7284"),Color("86fbe0"),Color("ffdc62")]
static func sheet(life:bool)->Texture2D:
	return preload("res://assets/close/lenco_vida.png") if life else preload("res://assets/close/lenco.png")
