extends BaseTeste
## Ondas e chefe com janela, para conferir por imagem.


func _foto(nome: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			await RenderingServer.frame_post_draw
			arvore.root.get_texture().get_image().save_png("%s/%s.png" % [a.trim_prefix("--fotos="), nome])


func _partida(modo: String, n: int) -> Node:
	var s := arvore.root.get_node("Sessao")
	s.config = s.de_modo(catalogo().item(modo))
	s.config.merge({"semente": 3, "participantes": n, "modelo": "barbaro"}, true)
	s.volta = ""
	arvore.change_scene_to_file("res://scenes/Main.tscn")
	await arvore.create_timer(1.0).timeout
	return arvore.current_scene


func test_ondas_e_chefe_na_tela() -> void:
	var m := await _partida("mode.sobrevivencia", 3)
	await _foto("on_0")
	m.partida._prox_onda = m.partida.duracao
	await arvore.create_timer(0.35).timeout
	var j: Combatente = m.partida.jogador
	await _foto("on_1")
	m = await _partida("mode.chefe", 2)
	j = m.partida.jogador
	m.partida._prox_onda = m.partida.duracao
	await arvore.create_timer(1.5).timeout
	var ch: Combatente = m.partida.chefe()
	certo(ch != null, "chefe em jogo")
	ch.controlador = null
	j.estado.vida_max = 9999
	j.estado.vida = 9999
	j.global_position = Vector3(0, 0, 20)
	j.controlador.yaw = 0.0
	ch.global_position = Vector3(0.5, 0, 14.5)
	ch.olhar_para(Vector3(0, 0, 1))
	await arvore.create_timer(0.3).timeout
	var n := 2
	for acao in [[-1, 0.8], [-1, 0.2], [0, 1.05], [0, 0.25], [1, 0.95], [1, 0.3]]:
		if n % 2 == 0:
			ch.estado.fase = EstadoCombate.Fase.LIVRE
			ch.estado.recargas = [0.0, 0.0, 0.0]
			ch.estado.energia = 100
			ch.intencao.mira = j.torso()
			if acao[0] < 0:
				ch.estado.atacar(ch.frente)
			else:
				ch.estado.conjurar(acao[0])
		await arvore.create_timer(acao[1]).timeout
		await _foto("on_%d" % n)
		n += 1
		if n % 2 == 0:
			await arvore.create_timer(1.6).timeout
			j.global_position = Vector3(0, 0, 20)
	ch.estado.vida = 1
	m.partida._terminar(0)
	await arvore.create_timer(1.6).timeout
	await _foto("on_8")
	m.hud._ir_menu()
	await arvore.create_timer(0.5).timeout
	arvore.current_scene._escolher_modo("mode.sobrevivencia", arvore.root.get_node("Dados").catalogo.item("mode.sobrevivencia"))
	await arvore.create_timer(0.4).timeout
	await _foto("on_9")
	Engine.time_scale = 1.0
	var s := arvore.root.get_node("Sessao")
	s.config = s.PADRAO.duplicate()
	arvore.unload_current_scene()
	await esperar_fisica(3)
