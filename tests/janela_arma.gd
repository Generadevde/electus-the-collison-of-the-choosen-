extends BaseTeste
## Editor de armas, treinamento e Criações com janela, para conferir por imagem.


func _foto(nome: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			await arvore.create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			arvore.root.get_texture().get_image().save_png("%s/%s.png" % [a.trim_prefix("--fotos="), nome])


func test_editor_de_armas_treino_e_lista() -> void:
	var s := arvore.root.get_node("Sessao")
	Criacoes.pasta = "user://teste_janela"
	s.arma = null
	arvore.change_scene_to_file("res://scenes/EditorArma.tscn")
	await esperar_fisica(20)
	var ed := arvore.current_scene
	ed.ed.arma.model = "espada_larga"
	ed._por_cor("3fd9c2")
	await _foto("ar_lamina")
	ed.ed.trocar_classe("class.distancia")
	ed.ed.arma.model = "cajado"
	ed._por_cor("a25bff")
	ed._tudo()
	await _foto("ar_cajado")
	ed.salvar()
	igual(Criacoes.listar().size(), 1, "salvou pela tela")
	ed.testar()
	await arvore.create_timer(1.5).timeout
	var m := arvore.current_scene
	igual(m.name, &"Main", "Testar abre o treinamento")
	var j: Combatente = m.partida.jogador
	j.controlador.pitch = -4.0
	await esperar_fisica(5)
	for i in 2:
		j.estado.atacar(j.frente)
		await esperar_fisica(33 if i == 1 else 110)
	await _foto("ar_treino")
	m.hud._ir_menu()
	await esperar_fisica(10)
	igual(arvore.current_scene.ed.arma.model, "cajado", "volta ao editor com a arma")
	var a := EdicaoArena.nova("Colina do norte")
	a.salvar()
	arvore.change_scene_to_file("res://scenes/Menu.tscn")
	await esperar_fisica(10)
	arvore.current_scene.criacoes()
	await _foto("ar_lista")
	arvore.current_scene.nova_partida()
	await _foto("ar_nova")
	for c in Criacoes.listar():
		Criacoes.apagar(c.id)
	DirAccess.remove_absolute(Criacoes.pasta)
	Criacoes.pasta = Criacoes.PASTA_PADRAO
	s.arma = null
	s.config = s.PADRAO.duplicate()
	arvore.unload_current_scene()
	await esperar_fisica(3)
