extends RefCounted
## Teclado e controle compartilham as mesmas ações do InputMap.

const KEYS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"attack": [KEY_J, KEY_Z],
	"strong": [KEY_K, KEY_X],
	"jump": [KEY_SPACE],
	"toy": [KEY_I, KEY_V],
	"special": [KEY_L, KEY_C],
	"run": [KEY_SHIFT],
	"dodge": [KEY_F, KEY_CTRL],
	"pause": [KEY_ENTER, KEY_ESCAPE, KEY_P],
	"toy_prev": [KEY_Q, KEY_U],
	"toy_next": [KEY_E, KEY_O],
}
## Gatilhos do controle (L2 e R2) trocam o brinquedo da mão.
const TRIGGERS := {
	"toy_prev": JOY_AXIS_TRIGGER_LEFT,
	"toy_next": JOY_AXIS_TRIGGER_RIGHT,
}
const PAD_MOVES := {
	"move_left": JOY_BUTTON_DPAD_LEFT,
	"move_right": JOY_BUTTON_DPAD_RIGHT,
	"move_up": JOY_BUTTON_DPAD_UP,
	"move_down": JOY_BUTTON_DPAD_DOWN,
}
const STICKS := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0],
	"move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	"move_down": [JOY_AXIS_LEFT_Y, 1.0],
}
## Botões padrão do controle; o jogador pode trocar na pausa (ver Settings.pad).
const PAD_DEFAULT := {
	"attack": JOY_BUTTON_X,
	"strong": JOY_BUTTON_Y,
	"jump": JOY_BUTTON_A,
	"toy": JOY_BUTTON_RIGHT_SHOULDER,
	"special": JOY_BUTTON_B,
	"run": JOY_BUTTON_LEFT_SHOULDER,
	"pause": JOY_BUTTON_START,
}
const KEY_NAMES := {
	"toy_prev": "Q",
	"toy_next": "E",
	"attack": "J",
	"strong": "K",
	"jump": "ESPAÇO",
	"toy": "I",
	"special": "L",
	"run": "SHIFT",
	"dodge": "F",
	"pause": "ENTER",
}
const PAD_NAMES := {
	0: "A",
	1: "B",
	2: "X",
	3: "Y",
	4: "BACK",
	6: "START",
	7: "L3",
	8: "R3",
	9: "LB",
	10: "RB",
}

## Reconstrói o mapa no início da partida e após o remapeamento na pausa.
## O dispositivo -1 aceita também controles conectados durante o jogo.
static func register_actions() -> void:
	for action in KEYS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, 0.35)
		for key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
		var button: int = PAD_MOVES.get(action, _pad_button(action))
		if button >= 0:
			var ev := InputEventJoypadButton.new()
			ev.device = -1
			ev.button_index = button
			InputMap.action_add_event(action, ev)
		if TRIGGERS.has(action):
			_add_axis(action, TRIGGERS[action], 1.0)
		if STICKS.has(action):
			_add_axis(action, STICKS[action][0], STICKS[action][1])

static func _add_axis(action: String, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = -1
	event.axis = axis
	event.axis_value = value
	InputMap.action_add_event(action, event)

## No controle, esquivar e correr dividem o botão: apertar rola, continuar segurando sai correndo.
static func _pad_button(action: String) -> int:
	var binding := "run" if action == "dodge" else action
	return int(Settings.pad.get(binding, PAD_DEFAULT.get(binding, -1)))

## Nome do botão de uma ação no aparelho em uso, para as dicas da tela.
static func label(action: String, using_pad: bool) -> String:
	if not using_pad:
		return KEY_NAMES[action]
	if TRIGGERS.has(action):
		return "L2" if action == "toy_prev" else "R2"
	var button := _pad_button(action)
	return PAD_NAMES.get(button, "BOTÃO %d" % button)
