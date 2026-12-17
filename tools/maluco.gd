extends SceneTree
## Jogador maluco: clica em botões, muda opções e aperta teclas ao acaso, para achar erros que os testes não imaginam.
## Uso: XDG_DATA_HOME=$(mktemp -d) tools/godot.sh --headless --fixed-fps 60 --path . -s res://tools/maluco.gd -- semente passos
## Com XDG_DATA_HOME numa pasta nova, os salvos do jogador ficam intactos. Erros de script aparecem na saída.

const TECLAS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE, KEY_SHIFT, KEY_E, KEY_R, KEY_Z, KEY_V, KEY_C, KEY_Q, KEY_F, KEY_G,
	KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_M, KEY_I, KEY_T, KEY_TAB, KEY_ESCAPE, KEY_H, KEY_X, KEY_B]
var _r := RandomNumberGenerator.new()
var _rico := false
var _telas := {}
var _cliques := {}


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	if OS.get_environment("XDG_DATA_HOME") == "":
		print("Defina XDG_DATA_HOME para não mexer nos salvos de verdade.")
		quit(1)
		return
	_r.seed = int(a[0]) if a.size() > 0 else 1
	var passos := int(a[1]) if a.size() > 1 else 3000
	# Conforme a semente: do menu, no mundo já rico (um tamanho de cada vez) ou direto num editor.
	var cena := "res://scenes/Menu.tscn"
	match _r.seed % 3:
		1:
			cena = "res://scenes/Mundo.tscn"
			var tam := _r.randi() % 4
			var j: Object = load("res://scripts/mundo/jornada.gd")
			j.comecar(j.ofertas(_r.randi(), tam)[0], "Teste", "lutador", _r.randi(), tam)
			j.d.moedas = 90000
			j.d.fama = 5000
			_rico = true
		2:
			cena = "res://scenes/Editor%s.tscn" % ["Arena", "Arma", "Efeito", "Magia", "Personagem"][_r.randi() % 5]
	change_scene_to_file(cena)
	for i in 5:
		await process_frame
	for n in passos:
		if current_scene == null:
			await process_frame
			continue
		_telas[current_scene.scene_file_path] = _telas.get(current_scene.scene_file_path, 0) + 1
		if _rico and current_scene.scene_file_path.ends_with("Main.tscn") and _r.randf() < 0.04:
			_mundo()
		var livres := _controles()
		if not livres.is_empty() and _r.randf() < 0.6:
			_clicar(livres[_r.randi() % livres.size()])
		else:
			await _teclar()
		for k in _r.randi_range(1, 12):
			await process_frame
	print("MALUCO semente %s: %d passos, telas %s, %d botões diferentes, nós soltos %d" % [_r.seed, passos, _telas, _cliques.size(), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	if OS.get_cmdline_user_args().has("--soltos"):
		Node.print_orphan_nodes()
	quit()


## Anda até um ponto da região, viaja para a vizinha ou abre uma janela da cidade, sem esperar a caminhada.
func _mundo() -> void:
	for e in current_scene.find_children("*", "Exploracao", true, false):
		if e.pontos.is_empty() or e._saindo or e._mundo.visible or e._eu() == null:
			return
		var p: Dictionary = e.pontos[_r.randi() % e.pontos.size()]
		if not p.nome.begins_with("Ir para") or _r.randf() < 0.4:
			_cliques["ponto " + p.nome] = true
			p.acao.call()


func _controles() -> Array:
	return root.find_children("*", "BaseButton", true, false).filter(func(b):
		return b.is_visible_in_tree() and not b.disabled and not _sair(b) and (b.can_process()))


func _sair(b: BaseButton) -> bool:
	var t: String = b.text if b is Button else ""
	if _rico and (t.to_lower().contains("menu") or t.contains("Montar uma magia") or t.contains("Apagar")):
		return true  # fica no mundo
	return t.contains("Sair do jogo") or t.strip_edges().ends_with("Sair") or t.contains("Fechar o jogo") or t.contains("arquivo") or t.contains("Importar") or t.contains("Exportar")


func _clicar(b: BaseButton) -> void:
	_cliques[(b.text if b is Button else b.name) + str(b.get_parent().get_child_count())] = true
	if b is OptionButton:
		if b.item_count > 0:
			var i: int = _r.randi() % int(b.item_count)
			if not b.is_item_disabled(i):
				b.select(i)
				b.item_selected.emit(i)
	elif b.toggle_mode:
		b.button_pressed = not b.button_pressed
		if is_instance_valid(b):
			b.pressed.emit()
	else:
		b.pressed.emit()


func _teclar() -> void:
	var ev: InputEvent
	if _r.randf() < 0.35:
		ev = InputEventMouseButton.new()
		ev.button_index = [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP][_r.randi() % 4]
		ev.position = Vector2(_r.randf() * 1600, _r.randf() * 900)
	elif _r.randf() < 0.3:
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(_r.randf_range(-400, 400), _r.randf_range(-60, 60))
		Input.parse_input_event(m)
		return
	else:
		ev = InputEventKey.new()
		ev.keycode = TECLAS[_r.randi() % TECLAS.size()]
		ev.physical_keycode = ev.keycode
	ev.pressed = true
	Input.parse_input_event(ev)
	for k in _r.randi_range(1, 25):
		await process_frame
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
