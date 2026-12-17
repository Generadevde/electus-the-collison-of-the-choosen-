extends BaseTeste
## Magias com janela, para conferir por imagem.


func _foto(nome: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			await RenderingServer.frame_post_draw
			arvore.root.get_texture().get_image().save_png("%s/%s.png" % [a.trim_prefix("--fotos="), nome])


func test_magias_na_tela() -> void:
	var s := arvore.root.get_node("Sessao")
	s.config = s.treino()
	s.config.magias = true
	arvore.change_scene_to_file("res://scenes/Main.tscn")
	await arvore.create_timer(1.5).timeout
	var m := arvore.current_scene
	var j: Combatente = m.partida.jogador
	var alvo: Combatente = m.resolver.participantes[2]
	j.controlador.pitch = -4.0
	await esperar_fisica(5)
	certo(j.estado.conjurar(0), "orbe")
	await esperar_fisica(16)
	await _foto("mg_conjura")
	await esperar_fisica(12)
	await _foto("mg_orbe")
	await esperar_fisica(8)
	await _foto("mg_explode")
	alvo.estado.receber_escudo(40, 5.0)
	certo(j.estado.conjurar(1), "égide")
	await esperar_fisica(40)
	await _foto("mg_egide")
	j.global_position = alvo.global_position + Vector3(0, 0, 2.5)
	j.estado.energia = 100.0
	await esperar_fisica(20)
	certo(j.estado.conjurar(2), "pulso")
	await esperar_fisica(22)
	await _foto("mg_pulso")
	s.config = s.PADRAO.duplicate()
	arvore.unload_current_scene()
	await esperar_fisica(3)
