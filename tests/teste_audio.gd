extends BaseTeste
## Sons próprios, canais de volume e estado da trilha.

const P := "user://teste_audio"


func _limpar() -> void:
	if DirAccess.dir_exists_absolute(P):
		for f in DirAccess.get_files_at(P):
			DirAccess.remove_absolute(P + "/" + f)
		DirAccess.remove_absolute(P)
	AudioProprio.pasta = "user://audio"


func test_importar_associar_e_apagar() -> void:
	_limpar()
	AudioProprio.pasta = P
	var origem := ProjectSettings.globalize_path("user://teste_bip.wav")
	Sons.fluxo("clique").save_to_wav(origem)
	igual(AudioProprio.importar(origem), "", "WAV aceito")
	igual(AudioProprio.importar(origem), "", "outra cópia")
	var ids := AudioProprio.lista().map(func(r): return r.id)
	AudioProprio.mudar(ids[0], "gatilho", "impacto")
	AudioProprio.mudar(ids[1], "gatilho", "impacto")
	igual(AudioProprio.lista().map(func(r): return r.gatilho), ["", "impacto"], "um arquivo por momento")
	AudioProprio.mudar(ids[1], "volume", 0.4)
	AudioProprio._de = ""
	igual(AudioProprio.para("impacto").volume, 0.4, "relido do disco")
	certo(AudioProprio.para("bloqueio").is_empty(), "os outros seguem com o som do jogo")
	AudioProprio.apagar(ids[1])
	certo(AudioProprio.para("impacto").is_empty(), "apagado volta ao padrão")
	var ruim := FileAccess.open("user://teste_ruim.ogg", FileAccess.WRITE)
	ruim.store_string("isto não é áudio")
	ruim.close()
	certo(AudioProprio.importar("user://teste_ruim.txt") != "", "extensão recusada")
	igual(AudioProprio.lista().size(), 1, "lista intacta")
	DirAccess.remove_absolute("user://teste_ruim.ogg")
	DirAccess.remove_absolute(origem)
	_limpar()


func test_canais_e_arquivos_da_trilha() -> void:
	for c in ["Musica", "Ambiente", "Combate", "Interface"]:
		certo(AudioServer.get_bus_index(c) > 0, "canal " + c)
	var duracoes := {}
	for t in ["medieval", "futurista"]:
		for k in ["base", "combate", "final"]:
			duracoes[snappedf(load("res://assets/electus/audio/%s_%s.ogg" % [t, k]).get_length(), 0.01)] = true
	igual(duracoes.size(), 1, "camadas do mesmo tamanho")


func test_trilha_segue_a_partida() -> void:
	var s := arvore.root.get_node("Sessao")
	var T: GDScript = load("res://scripts/util/trilha.gd")
	s.config = s.de_modo(catalogo().item("mode.equipes"))
	s.config.semente = 2
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	var p: MatchController = m.partida
	igual(T.avaliar(null, false), 0, "sem partida: menu")
	igual(T.avaliar(p, false), 1, "explorar")
	igual(T.avaliar(p, true), 2, "combate")
	for c in m.resolver.participantes.slice(3):
		c.estado.vida = 0
		c.estado.morrer()
	igual(T.avaliar(p, false), 3, "três vivos: final")
	p.terminou = true
	igual(T.avaliar(p, true), 4, "resultado")
	m.queue_free()
	await arvore.process_frame
	await arvore.process_frame
	s.config = s.PADRAO.duplicate()
