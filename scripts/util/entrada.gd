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
	"magia_1": [KEY_Q], "magia_2": [KEY_F], "magia_3": [KEY_G], "assumir": [KEY_B], "camera_livre": [KEY_L], "treino": [KEY_T], "mapa": [KEY_M], "zoom_mais": [KEY_EQUAL, KEY_KP_ADD], "zoom_menos": [KEY_MINUS, KEY_KP_SUBTRACT],
	"primeira_pessoa": [KEY_P], "mapa_mais": [KEY_PAGEUP], "mapa_menos": [KEY_PAGEDOWN],
	"reiniciar": [KEY_ENTER, KEY_KP_ENTER],
	"soltar_mouse": [KEY_ESCAPE], "placar": [KEY_TAB],
}
## Ações que o jogador pode trocar nas Configurações, na ordem da tela. As outras (Esc, Enter) ficam fixas.
const TROCAVEIS := [
	["mover_frente", "Andar para a frente"], ["mover_tras", "Andar para trás"], ["mover_esquerda", "Andar para a esquerda"],
	["mover_direita", "Andar para a direita"], ["correr", "Correr"], ["pular", "Pular"], ["agachar", "Agachar"], ["esquivar", "Esquivar"],
	["arma_1", "Arma 1"], ["arma_2", "Arma 2"], ["util_1", "Utilitário 1"], ["util_2", "Utilitário 2"],
	["magia_1", "Magia 1"], ["magia_2", "Magia 2"], ["magia_3", "Magia 3"], ["recarregar", "Recarregar"], ["trocar_modo", "Trocar modo de tiro"],
	["ativa_arma", "Habilidade da arma"], ["ativa_traje", "Habilidade do traje"], ["apanhar", "Apanhar ou falar"], ["descartar", "Largar"],
	["placar", "Placar e mochila"], ["mapa", "Minimapa"], ["primeira_pessoa", "Primeira pessoa"], ["camera_livre", "Câmera livre (observando)"],
	["assumir", "Assumir bot (observando)"], ["treino", "Treino"],
]
const BOTOES := {
	"atacar": MOUSE_BUTTON_LEFT,
	"guardar": MOUSE_BUTTON_RIGHT,
}


func _init() -> void:
	registrar(TECLAS, BOTOES)


func _ready() -> void:
	aplicar(Preferencias.obter("teclas"))
	Preferencias.mudou.connect(func(): aplicar(Preferencias.obter("teclas")))


## Teclas que valem para a ação: a escolhida pelo jogador ou a padrão.
static func teclas_de(acao: String, trocas: Dictionary) -> Array:
	return [int(trocas[acao])] if trocas.has(acao) else TECLAS.get(acao, [])


## Troca a tecla de uma ação. Se outra ação trocável já usava essa tecla, ela fica com a tecla antiga desta — assim
## nunca sobram duas ações na mesma tecla. Devolve o novo dicionário de trocas (ação -> tecla).
static func trocar(trocas: Dictionary, acao: String, tecla: int) -> Dictionary:
	var r := trocas.duplicate()
	var antiga: Array = teclas_de(acao, trocas)
	for t in TROCAVEIS:
		if t[0] != acao and teclas_de(t[0], trocas).has(tecla):
			r[t[0]] = antiga[0] if not antiga.is_empty() else KEY_NONE
	r[acao] = tecla
	for k in r.keys():      # o que voltou ao padrão não precisa ficar guardado
		if TECLAS.has(k) and TECLAS[k].size() == 1 and TECLAS[k][0] == int(r[k]):
			r.erase(k)
	return r


## Ações trocáveis que dividem a mesma tecla (deve ficar sempre vazio).
static func conflitos(trocas: Dictionary) -> Array:
	var visto := {}
	var r := []
	for t in TROCAVEIS:
		for k in teclas_de(t[0], trocas):
			if visto.has(k):
				r.append([visto[k], t[0]])
			visto[k] = t[0]
	return r


static func aplicar(trocas: Dictionary) -> void:
	for acao in TECLAS:
		if not InputMap.has_action(acao):
			continue
		for ev in InputMap.action_get_events(acao):
			if ev is InputEventKey:
				InputMap.action_erase_event(acao, ev)
		for k in teclas_de(acao, trocas):
			if k == KEY_NONE:
				continue
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(acao, ev)


## Nome curto da tecla de uma ação, para textos de ajuda ("Shift", "Espaço", "Q").
static func nome(acao: String) -> String:
	var ks := teclas_de(acao, Preferencias.obter("teclas"))
	if ks.is_empty() or ks[0] == KEY_NONE:
		return "—"
	return nome_tecla(ks[0])


static func nome_tecla(k: int) -> String:
	var pt := {KEY_SPACE: "Espaço", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_ENTER: "Enter",
		KEY_ESCAPE: "Esc", KEY_PAGEUP: "PgUp", KEY_PAGEDOWN: "PgDn", KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→",
		KEY_EQUAL: "+", KEY_MINUS: "−", KEY_BACKSPACE: "Apagar", KEY_CAPSLOCK: "Caps"}
	return pt.get(k, OS.get_keycode_string(k))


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
