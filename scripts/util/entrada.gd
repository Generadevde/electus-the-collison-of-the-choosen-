extends Node
## Registra as ações de entrada em código (mais fácil de revisar que o project.godot).

const TECLAS := {
	"mover_frente": [KEY_W], "mover_tras": [KEY_S],
	"mover_esquerda": [KEY_A], "mover_direita": [KEY_D],
	"esquivar": [KEY_ALT],
	"pular": [KEY_SPACE], "correr": [KEY_SHIFT], "agachar": [KEY_CTRL],
	"arma_1": [KEY_1], "arma_2": [KEY_2],
	"util_1": [KEY_3], "util_2": [KEY_4],
	"trocar_modo": [KEY_Z], "recarregar": [KEY_R], "ativa_arma": [KEY_V], "ativa_traje": [KEY_C], "apanhar": [KEY_E], "descartar": [KEY_X],
	"magia_1": [KEY_Q], "magia_2": [KEY_F], "magia_3": [KEY_G], "assumir": [KEY_B], "camera_livre": [KEY_C], "treino": [KEY_T], "mapa": [KEY_M], "zoom_mais": [KEY_EQUAL, KEY_KP_ADD], "zoom_menos": [KEY_MINUS, KEY_KP_SUBTRACT],
	"primeira_pessoa": [KEY_P], "mapa_mais": [KEY_PAGEUP], "mapa_menos": [KEY_PAGEDOWN],
	"reiniciar": [KEY_ENTER, KEY_KP_ENTER],
	"soltar_mouse": [KEY_ESCAPE],
}
const BOTOES := {
	"atacar": MOUSE_BUTTON_LEFT,
	"guardar": MOUSE_BUTTON_RIGHT,
}


func _init() -> void:
	registrar(TECLAS, BOTOES)


static func registrar(teclas: Dictionary, botoes: Dictionary) -> void:
	for acao in teclas:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
		for k in teclas[acao]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(acao, ev)
	for acao in botoes:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
		var ev := InputEventMouseButton.new()
		ev.button_index = botoes[acao]
		InputMap.action_add_event(acao, ev)
