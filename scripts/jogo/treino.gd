class_name Treino
extends Node
## Campo de treinamento: alvos que voltam, comportamento à escolha e registro de dano.

const MODOS := [["Parado", "parado"], ["Sempre em guarda", "guarda"], ["Luta", "luta"]]

var partida: MatchController
var modo := "parado"
var alvos := 3
var registro: Array[String] = []
var total := 0
var _inicio_dano := -1.0
var _caiu := {}             ## Combatente -> quando volta
var _pos := {}
var _txt: Label
var _painel: PanelContainer
var _ui: Control


class Boneco extends Node:
	var guardar := false
	var corpo: Combatente

	func ler_intencao() -> Intencao:
		var i := Intencao.new()
		i.olhar = corpo.frente
		i.guardar = guardar
		return i


func montar(p: MatchController, hud: Hud) -> void:
	partida = p
	process_mode = Node.PROCESS_MODE_ALWAYS
	p.rodada_iniciada.connect(_ao_iniciar)
	p.resolver.impacto.connect(_ao_impactar)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = Estilo.tema()
	hud.add_child(_ui)
	_txt = Estilo.rotulo("", 17)
	var r := Estilo.painel([_txt])
	r.custom_minimum_size.x = 350
	r.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	r.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_ui.add_child(r)


func _ao_iniciar(_n: int) -> void:
	_caiu.clear()
	_pos.clear()
	zerar()
	var ps := partida.resolver.participantes
	# Três alvos em leque, à frente do jogador, na faixa sul do Pátio, que não tem cobertura.
	ps[0].global_position = Vector3(0, 0, 21)
	ps[0].olhar_para(Vector3.FORWARD)
	if partida.jogador:
		partida.jogador.controlador.yaw = 0.0
	for i in range(1, ps.size()):
		_pos[ps[i]] = Vector3((i - 2) * 3.5, 0, 15)
	aplicar()


## Troca o comportamento e a quantidade de alvos ativos.
func aplicar() -> void:
	var ps := partida.resolver.participantes
	for i in range(1, ps.size()):
		var c := ps[i]
		c.estado.nome = "Alvo %d" % i
		var ativo := i <= alvos
		var cerebro: Node = c.get_node_or_null("BotBrain")
		var b: Boneco = c.get_node_or_null("Boneco")
		if b == null:
			b = Boneco.new()
			b.name = "Boneco"
			b.corpo = c
			c.add_child(b)
		b.guardar = modo == "guarda"
		c.controlador = cerebro if modo == "luta" and ativo else b
		c.reviver(_pos[c] if ativo else Vector3(-23 + i * 2, 0, -23))
		c.olhar_para(ps[0].global_position - c.global_position)
		_caiu.erase(c)


func zerar() -> void:
	registro.clear()
	total = 0
	_inicio_dano = -1.0
	_escrever()


func _ao_impactar(a: Combatente, b: Combatente, dano: int, guardado: bool) -> void:
	registro.append("%s → %s   %d%s" % [a.estado.nome if a else "Zona", b.estado.nome, dano, "  (guardado)" if guardado else ""])
	if registro.size() > 9:
		registro.pop_front()
	if a == partida.resolver.participantes[0]:
		if _inicio_dano < 0.0:
			_inicio_dano = partida.duracao
		total += dano
	_escrever()


func dps() -> float:
	return total / maxf(partida.duracao - _inicio_dano, 1.0) if _inicio_dano >= 0.0 else 0.0


func _escrever() -> void:
	if _txt:
		_txt.text = "Registro de dano\n" + "\n".join(registro) + "\n\nTotal %d   ·   %.1f por segundo" % [total, dps()]


func _physics_process(_d: float) -> void:
	if get_tree().paused:
		return
	for c in partida.resolver.participantes:
		if not c.estado.vivo() and not _caiu.has(c):
			_caiu[c] = partida.duracao + 1.5
		elif _caiu.has(c) and partida.duracao >= _caiu[c]:
			_caiu.erase(c)
			c.reviver(_pos.get(c, Vector3(0, 0, 21)))


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("treino"):
		abrir_opcoes(_painel == null)


func abrir_opcoes(sim: bool) -> void:
	if _painel:
		_painel.queue_free()
		_painel = null
	PlayerInput.mouse_livre = sim
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if sim else Input.MOUSE_MODE_CAPTURED
	if not sim:
		return
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(Estilo.rotulo("Treinamento", 28))
	v.add_child(Estilo.escolha("Alvos", [["1", 1], ["2", 2], ["3", 3]], alvos, func(x): alvos = x; aplicar()))
	v.add_child(Estilo.escolha("Comportamento", MODOS, modo, func(x): modo = x; aplicar()))
	v.add_child(Estilo.botao("Zerar registro", zerar))
	v.add_child(Estilo.principal("Fechar  (T)", abrir_opcoes.bind(false)))
	_painel = Estilo.painel([v])
	_painel.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 22)
	_painel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_ui.add_child(_painel)
