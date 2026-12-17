extends BaseTeste
## Editor e telas de início com janela, por cliques simulados. Roda com tools/testar_janela.sh.


func _clicar(p: Vector2) -> void:
	for baixo in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = baixo
		e.position = p
		e.global_position = p
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if baixo else 0
		Input.parse_input_event(e)
		await esperar_fisica(3)


func _foto(nome: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			await arvore.create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			arvore.root.get_texture().get_image().save_png("%s/%s.png" % [a.trim_prefix("--fotos="), nome])


func _botao(pai: Node, txt: String) -> Button:
	for b in pai.find_children("*", "Button", true, false):
		if b.text.contains(txt) and b.is_visible_in_tree():
			return b
	return null


func test_editor_por_cliques() -> void:
	var sessao := arvore.root.get_node("Sessao")
	sessao.edicao = null
	arvore.change_scene_to_file("res://scenes/EditorArena.tscn")
	await esperar_fisica(20)
	var ed := arvore.current_scene
	await arvore.create_timer(2.5).timeout
	await _clicar(_botao(ed, "Estruturas").get_global_rect().get_center())
	await esperar_fisica(3)
	await _clicar(_botao(ed, "Muro com porta").get_global_rect().get_center())
	await _clicar(Vector2(900, 430))
	igual(ed.ed.mapa.modules.size(), 1, "clique coloca o módulo")
	await _clicar(Vector2(1150, 500))
	igual(ed.ed.mapa.modules.size(), 2, "segundo clique coloca outro")
	await _foto("ed_estruturas")
	await _clicar(_botao(ed, "Terreno").get_global_rect().get_center())
	await esperar_fisica(12)
	await _clicar(_botao(ed, "Elevar").get_global_rect().get_center())
	var alto: float = Array(ed.ed.relevo.h).max()
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(800, 330)
	e.global_position = e.position
	Input.warp_mouse(e.position)
	Input.parse_input_event(e)
	await arvore.create_timer(0.9).timeout
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await esperar_fisica(4)
	certo(Array(ed.ed.relevo.h).max() > alto + 0.5, "pincel eleva o terreno")
	await _foto("ed_terreno")
	var n: int = ed.ed.mapa.modules.size()
	ed.testar()
	await arvore.create_timer(3.0).timeout
	certo(arvore.current_scene.name == "Main", "Testar abre a partida")
	await _foto("ed_teste")
	arvore.current_scene.hud._ir_menu()
	await esperar_fisica(10)
	igual(arvore.current_scene.ed.mapa.modules.size(), n, "volta ao editor com a arena intacta")
	sessao.edicao = null
	arvore.unload_current_scene()
	await esperar_fisica(3)


func test_escolher_inicio_no_mapa() -> void:
	var sessao := arvore.root.get_node("Sessao")
	sessao.config = sessao.battle_royale(7, "difficulty.facil", false)
	sessao.config.inicio = "livre"
	arvore.change_scene_to_file("res://scenes/Main.tscn")
	await esperar_fisica(20)
	var m := arvore.current_scene
	await _clicar(m.hud._escolha._mapa.get_global_rect().get_center() + Vector2(100, 80))
	await _foto("livre")
	await _clicar(_botao(m, "Começar aqui").get_global_rect().get_center())
	await esperar_fisica(5)
	certo(m.partida.jogador != null and m.partida.jogador.global_position.distance_to(Vector3(44, 0, 35)) < 4.0, "nasce no ponto clicado")
	sessao.config.inicio = "queda"
	m.partida.config.inicio = "queda"
	m.partida.iniciar_rodada()
	await arvore.create_timer(1.5).timeout
	await _foto("queda")
	arvore.unload_current_scene()
	await esperar_fisica(3)
	sessao.config = sessao.PADRAO.duplicate()
