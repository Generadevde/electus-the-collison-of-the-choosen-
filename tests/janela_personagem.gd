extends BaseTeste
## Editor de personagens com janela, para conferir por imagem.


func _foto(nome: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			await arvore.create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			arvore.root.get_texture().get_image().save_png("%s/%s.png" % [a.trim_prefix("--fotos="), nome])


func test_editor_de_personagens() -> void:
	var s := arvore.root.get_node("Sessao")
	Criacoes.pasta = "user://teste_janela"
	s.personagem = null
	arvore.change_scene_to_file("res://scenes/EditorPersonagem.tscn")
	await esperar_fisica(20)
	var e := arvore.current_scene
	var i := 0
	for m in [["cavaleiro", "2f6fd0", "f1c40f"], ["mago", "c0392b", ""], ["ladina", "8e44ad", "3a3f46"], ["barbaro", "27ae60", ""], ["sentinela", "16a39a", "c0392b"]]:
		e.ed.ficha.model = m[0]
		e.ed.cor("cloth", m[1])
		e.ed.cor("metal", m[2])
		e.aba = i
		e._mostrar_aba()
		e._mostrar_modelo()
		e._giro.rotation.y = 0.4 if i != 2 else 3.4
		await _foto("pe_%d" % i)
		i += 1
	e.salvar()
	igual(Criacoes.listar().size(), 1, "salvou pela tela")
	e.testar()
	await arvore.create_timer(1.5).timeout
	igual(arvore.current_scene.partida.jogador.modelo, "sentinela", "testa com o personagem")
	await _foto("pe_5")
	arvore.current_scene.hud._ir_menu()
	await esperar_fisica(10)
	igual(arvore.current_scene.ed.ficha.model, "sentinela", "volta ao editor")
	for c in Criacoes.listar():
		Criacoes.apagar(c.id)
	DirAccess.remove_absolute(Criacoes.pasta)
	Criacoes.pasta = Criacoes.PASTA_PADRAO
	s.personagem = null
	s.config = s.PADRAO.duplicate()
	arvore.unload_current_scene()
	await esperar_fisica(3)
