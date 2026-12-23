extends BaseTeste
## Marco 7, sessão 3: Tab (placar e mochila), troca de teclas, fim do conflito da tecla C.


func test_teclas_padrao_sem_conflito() -> void:
	igual(Entrada.conflitos({}), [], "nenhuma ação trocável divide tecla no padrão")
	igual(Entrada.teclas_de("ativa_traje", {}), [KEY_C], "C é a habilidade do traje")
	certo(not Entrada.teclas_de("camera_livre", {}).has(KEY_C), "a câmera livre saiu do C")
	igual(Entrada.teclas_de("placar", {}), [KEY_TAB], "Tab é o placar")
	certo(InputMap.has_action("placar"), "ação registrada")


func test_trocar_tecla_troca_com_quem_usava() -> void:
	var t := Entrada.trocar({}, "pular", KEY_Q)
	igual(Entrada.teclas_de("pular", t), [KEY_Q], "pular no Q")
	igual(Entrada.teclas_de("magia_1", t), [KEY_SPACE], "a magia 1 ficou com o Espaço")
	igual(Entrada.conflitos(t), [], "sem conflito depois da troca")
	var u := Entrada.trocar(t, "pular", KEY_SPACE)
	igual(u, {}, "voltando tudo ao padrão, nada fica guardado")
	var livre := Entrada.trocar({}, "correr", KEY_J)
	igual(livre, {"correr": KEY_J}, "tecla sem dono: só muda a ação")
	# várias trocas seguidas nunca deixam duas ações na mesma tecla
	var x := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ks := [KEY_Q, KEY_E, KEY_SPACE, KEY_C, KEY_L, KEY_TAB, KEY_1, KEY_J, KEY_K, KEY_SHIFT]
	for n in 200:
		x = Entrada.trocar(x, Entrada.TROCAVEIS[rng.randi() % Entrada.TROCAVEIS.size()][0], ks[rng.randi() % ks.size()])
	igual(Entrada.conflitos(x), [], "200 trocas ao acaso, nenhum conflito")


func test_aplicar_muda_o_mapa_de_entrada() -> void:
	Entrada.aplicar({"pular": KEY_J})
	var tem_j := InputMap.action_get_events("pular").any(func(e): return e is InputEventKey and e.physical_keycode == KEY_J)
	var tem_espaco := InputMap.action_get_events("pular").any(func(e): return e is InputEventKey and e.physical_keycode == KEY_SPACE)
	certo(tem_j and not tem_espaco, "pular passou para o J")
	Entrada.aplicar({})
	certo(InputMap.action_get_events("pular").any(func(e): return e is InputEventKey and e.physical_keycode == KEY_SPACE), "padrão de volta")
	certo(InputMap.action_get_events("atacar").any(func(e): return e is InputEventMouseButton), "o botão do mouse continua no ataque")
	igual(Entrada.nome_tecla(KEY_SPACE), "Espaço", "nome em português")


func test_mochila_e_ajuda() -> void:
	var p := participante(Vector3.ZERO, Vector3.FORWARD)
	var l := Hud.mochila_linhas(p.estado)
	certo(l[0].contains("Espada") and l[0].contains("na mão"), "armas, com a da mão marcada: " + l[0])
	certo(l[-1].contains("fôlego"), "vida, proteção e fôlego")
	var txt := Hud.texto_teclas()
	certo(txt.contains("Tab placar e mochila") and txt.contains("L câmera livre") and txt.contains("Espaço pular"), "ajuda com as teclas reais")


func test_tab_mostra_placar_e_mochila_na_partida() -> void:
	var sessao := arvore.root.get_node("Sessao")
	sessao.config = sessao.PADRAO.duplicate()
	sessao.config.semente = 11
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	var h: Hud = m.find_children("*", "Hud", true, false)[0] if not m.find_children("*", "Hud", true, false).is_empty() else null
	certo(h != null, "a partida tem HUD")
	if h:
		Input.action_press("placar")
		await esperar_fisica(3)
		certo(h._tab != null and h._tab.is_inside_tree(), "Tab segurado mostra o painel")
		var textos := h._tab.find_children("*", "Label", true, false).map(func(x): return x.text) if h._tab else []
		certo(textos.any(func(x): return x.begins_with("Placar")) and textos.any(func(x): return x.begins_with("Mochila")), "placar e mochila: %s" % [textos.slice(0, 3)])
		Input.action_release("placar")
		await esperar_fisica(3)
		certo(h._tab == null, "soltou, fechou")
	m.queue_free()
	await arvore.process_frame
	await arvore.process_frame
