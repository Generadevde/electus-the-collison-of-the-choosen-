extends BaseTeste
## Simula teclado e mouse numa janela de verdade. Precisa de tela; roda com tools/testar_janela.sh [pasta_para_fotos].

func tecla(k: Key, baixo: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = baixo
	Input.parse_input_event(e)


func botao(b: MouseButton, baixo: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = baixo
	e.position = Vector2(800, 100)
	e.global_position = e.position
	Input.parse_input_event(e)


func toque(k: Key) -> void:
	tecla(k, true)
	await passos(3)
	tecla(k, false)
	await passos(2)


func passos(n: int) -> void:
	for i in n:
		await arvore.physics_frame


func test_jogar_com_teclado_e_mouse() -> void:
	var root := arvore.root
	var sessao := root.get_node("Sessao")
	sessao.config = sessao.battle_royale(1, "difficulty.facil", false, "map.vale")
	sessao.config.semente = 5
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(m)
	arvore.current_scene = m
	await passos(20)
	var j: Combatente = m.partida.jogador
	var e := j.estado
	m.resolver.participantes[1].controlador = null
	certo(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "mouse preso ao começar")
	var ini := j.global_position
	tecla(KEY_W, true)
	await passos(60)
	tecla(KEY_W, false)
	await passos(5)
	certo(absf(j.global_position.distance_to(ini) - 5.0) < 0.6, "W anda cerca de 5 m em 1 s (%.2f)" % j.global_position.distance_to(ini))
	var yaw := j.rotation.y
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(300, 0)
	Input.parse_input_event(mm)
	await passos(30)
	certo(absf(angle_difference(yaw, j.rotation.y)) > 0.4, "mouse gira o personagem")
	m.resolver.loot.criar("weapon.espada", 1, j.global_position)
	await toque(KEY_E)
	certo(e.arma_atual().id == "weapon.espada", "E apanha a espada")
	m.resolver.loot.criar("weapon.besta", 1, j.global_position)
	await toque(KEY_E)
	certo(e.arma_atual().id == "weapon.besta", "E apanha a besta no espaço livre")
	botao(MOUSE_BUTTON_LEFT, true)
	await passos(2)
	botao(MOUSE_BUTTON_LEFT, false)
	certo(e.fase == EstadoCombate.Fase.PREPARO, "botão esquerdo ataca")
	await passos(30)
	certo(m.resolver.projeteis.size() == 1, "a besta dispara")
	if m.resolver.projeteis.size() == 1:
		var cam: Camera3D = j.controlador.camera
		var f: Projetil = m.resolver.projeteis[0]
		# O ponto sob a mira: com relevo ele pode estar perto, e aí o ângulo com a câmera não serve de medida.
		var de := cam.global_position
		var ate := de - cam.global_transform.basis.z * 60.0
		var r: Dictionary = j.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, 1))
		var ponto: Vector3 = r.position if not r.is_empty() else ate
		var erro := rad_to_deg(Regras.horizontal(f.velocidade).angle_to(Regras.horizontal(ponto - j.global_position)))
		certo(erro < 6.0, "flecha vai para onde a mira aponta (%.1f°)" % erro)
	await passos(70)
	await toque(KEY_1)
	certo(e.espaco == 0, "1 troca para a espada")
	botao(MOUSE_BUTTON_RIGHT, true)
	await passos(5)
	certo(e.fase == EstadoCombate.Fase.GUARDA, "botão direito guarda")
	await foto("guarda")
	botao(MOUSE_BUTTON_RIGHT, false)
	await passos(5)
	await toque(KEY_ALT)
	certo(e.desde_esquiva < 0.5, "Alt esquiva")
	await passos(30)
	m.resolver.loot.criar("item.pocao", 1, j.global_position)
	await toque(KEY_E)
	e.vida = 40
	await toque(KEY_3)
	certo(e.fase == EstadoCombate.Fase.USO, "3 usa a poção")
	await passos(110)
	certo(e.vida == 90, "poção curou")
	await toque(KEY_X)
	certo(e.armas[0].is_empty(), "X larga a arma")
	await foto("dica")
	await toque(KEY_ESCAPE)
	certo(arvore.paused, "Esc pausa")
	await foto("pausa")
	m.hud.pausar(false)
	await passos(5)
	m.resolver.participantes[1].estado.vida = 1
	var b: Combatente = m.resolver.participantes[1]
	b.global_position = j.global_position + j.frente * 1.2
	await passos(3)
	botao(MOUSE_BUTTON_LEFT, true)
	await passos(2)
	botao(MOUSE_BUTTON_LEFT, false)
	await passos(60)
	certo(m.partida.terminou and m.partida.vencedor == j, "vitória no soco")
	await arvore.create_timer(1.2, true, false, true).timeout
	await foto("resultado")
	await toque(KEY_ENTER)
	await passos(5)
	certo(not m.partida.terminou and m.partida.rodada == 2, "Enter começa outra partida")
	m.queue_free()
	sessao.config = sessao.PADRAO.duplicate()


func foto(nome: String) -> void:
	var pasta := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			pasta = a.trim_prefix("--fotos=")
	if pasta == "":
		return
	await arvore.create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	arvore.root.get_texture().get_image().save_png("%s/real_%s.png" % [pasta, nome])
