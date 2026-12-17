extends BaseTeste
## Editores de magia e efeito e tela de perfil, para conferir por imagem.


func _foto(nome: String, espera := 0.4) -> void:
	await arvore.create_timer(espera).timeout
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			await RenderingServer.frame_post_draw
			arvore.root.get_texture().get_image().save_png("%s/%s.png" % [a.trim_prefix("--fotos="), nome])


func test_magia_efeito_e_perfil() -> void:
	var s := arvore.root.get_node("Sessao")
	Criacoes.pasta = "user://teste_janela2"
	for f in DirAccess.get_files_at(Criacoes.pasta):  # sobras de uma execução interrompida
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Criacoes.pasta.path_join(f)))
	s.efeito = null
	arvore.change_scene_to_file("res://scenes/EditorEfeito.tscn")
	await esperar_fisica(20)
	var e := arvore.current_scene
	e.ed.definir("color", "#ff6fb5")
	e.ed.definir("size", 1.6)
	e._relogio = 99.0
	await _foto("ed_0", 0.2)
	e.salvar()
	s.magia = EdicaoMagia.nova("Minha magia")  # o modo antigo, sem receita
	arvore.change_scene_to_file("res://scenes/EditorMagia.tscn")
	await esperar_fisica(20)
	e = arvore.current_scene
	e.ed.efeito(0, "slow")
	e.ed.efeito(1, "damage")
	e.ed.visual("impacto", s.efeito.fx.id)
	e._montar()
	e._relogio = 99.0
	await _foto("ed_1", 0.95)
	e.ed.forma("shield")
	e._montar()
	e._relogio = 99.0
	await _foto("ed_2", 0.9)
	e.ed.forma("pulse")
	e.ed.visual("impacto", "")
	e.ed.geral("cooldown_s", 20)
	e._montar()
	e._relogio = 99.0
	await _foto("ed_3", 0.6)
	e.salvar()
	igual(Criacoes.listar().size(), 2, "efeito e magia salvos: " + e.aviso.text)
	e.testar()
	await arvore.create_timer(1.2).timeout
	var j: Combatente = arvore.current_scene.partida.jogador
	igual(j.estado.magias.map(func(x): return x.name), ["Minha magia"], "treino com a magia")
	j.global_position = arvore.current_scene.resolver.participantes[1].global_position + Vector3(0, 0, 3)
	j.estado.conjurar(0)
	await _foto("ed_4", 0.5)
	Perfil.registrar({"id": "x", "modo": "Battle Royale", "mapa": "Vale das Ruínas", "tema": "theme.medieval", "venceu": true, "empate": false, "posicao": 1, "participantes": 16,
		"eliminacoes": 6, "dano": 700, "tempo": 240.0, "armas": {}, "personagem": "", "personagem_nome": ""}, Catalogo.carregar().dados.progression)
	arvore.change_scene_to_file("res://scenes/Menu.tscn")
	await esperar_fisica(20)
	arvore.current_scene.perfil()
	await _foto("ed_5")
	arvore.current_scene.criacoes()
	await _foto("ed_6")
	arvore.current_scene.configuracoes()
	await _foto("ed_7")
	AudioProprio.pasta = "user://teste_janela_audio"
	var bip := ProjectSettings.globalize_path("user://Sino da torre.wav")
	Sons.fluxo("onda").save_to_wav(bip)
	AudioProprio.importar(bip)
	DirAccess.remove_absolute(bip)
	arvore.current_scene.meus_sons()
	await _foto("ed_8")
	AudioProprio.apagar(AudioProprio.lista()[0].id)
	DirAccess.remove_absolute(AudioProprio.pasta + "/audio.json")
	DirAccess.remove_absolute(AudioProprio.pasta)
	AudioProprio.pasta = "user://audio"
	for c in Criacoes.listar():
		Criacoes.apagar(c.id)
	DirAccess.remove_absolute(Criacoes.pasta)
	Criacoes.pasta = Criacoes.PASTA_PADRAO
	for sub in ["/profiles", ""]:
		for f in DirAccess.get_files_at(Perfil.pasta + sub) if DirAccess.dir_exists_absolute(Perfil.pasta + sub) else PackedStringArray():
			DirAccess.remove_absolute(Perfil.pasta + sub + "/" + f)
	Perfil._dados = {}
	s.magia = EdicaoMagia.nova("Minha magia")  # o modo antigo, sem receita
	s.efeito = null
	s.config = s.PADRAO.duplicate()
	arvore.unload_current_scene()
	await esperar_fisica(3)
