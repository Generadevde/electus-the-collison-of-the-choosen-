extends BaseTeste
## Menu de regras, equipes, mata-mata e espectador com janela, para conferir por imagem.


func _foto(nome: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			await arvore.create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			arvore.root.get_texture().get_image().save_png("%s/%s.png" % [a.trim_prefix("--fotos="), nome])


func _tecla(acao: String) -> void:
	for p in [true, false]:
		var ev := InputEventAction.new()
		ev.action = acao
		ev.pressed = p
		Input.parse_input_event(ev)
	await esperar_fisica(4)


func test_menu_equipes_e_espectador() -> void:
	var s := arvore.root.get_node("Sessao")
	Criacoes.pasta = "user://teste_janela"
	arvore.change_scene_to_file("res://scenes/Menu.tscn")
	await esperar_fisica(10)
	var menu := arvore.current_scene
	menu.nova_partida()
	await _foto("mo_br")
	menu._escolher_modo("mode.mata_mata", catalogo().item("mode.mata_mata"))
	await esperar_fisica(5)
	await _foto("mo_mata")
	certo(menu.salvar_regras("Meu mata-mata"), "salva regras pela tela")
	await esperar_fisica(5)
	menu._escolher_modo("mode.equipes", catalogo().item("mode.equipes"))
	await esperar_fisica(5)
	menu._iniciar()
	await arvore.create_timer(2.5).timeout
	var m := arvore.current_scene
	igual(m.name, &"Main", "começou")
	igual(m.partida.config.equipes, 2, "duas equipes")
	await _foto("mo_equipes")
	m.partida.jogador.estado.vida = 0
	m.partida.jogador.estado.morrer()
	m.resolver.eliminado.emit(m.partida.jogador, null)
	m.resolver.caidos.emit([m.partida.jogador])
	await arvore.create_timer(3.0).timeout
	certo(m.partida.espectador.ativa, "espectador depois de cair")
	await _foto("mo_observa")
	await _tecla("camera_livre")
	certo(m.partida.espectador.livre, "câmera livre")
	await _tecla("camera_livre")
	await _tecla("assumir")
	certo(m.partida.jogador.controlador is PlayerInput and m.partida.jogador.estado.vivo(), "assumiu um bot pela tecla")
	await _foto("mo_assumiu")
	await _tecla("assumir")
	certo(m.partida.espectador.ativa, "devolveu pela tecla")
	m.partida._terminar(0)
	await arvore.create_timer(1.5).timeout
	await _foto("mo_fim")
	for c in Criacoes.listar():
		Criacoes.apagar(c.id)
	DirAccess.remove_absolute(Criacoes.pasta)
	Criacoes.pasta = Criacoes.PASTA_PADRAO
	arvore.root.get_node("Dados").recarregar()
	s.config = s.PADRAO.duplicate()
	arvore.unload_current_scene()
	await esperar_fisica(3)
