extends BaseTeste
## Marco 7: arena gigante com 100 participantes (modo Gigante, Vastidão), só bots.


func test_cem_bots_na_vastidao() -> void:
	var sessao := arvore.root.get_node("Sessao")
	sessao.config = sessao.de_modo(catalogo().item("mode.gigante"))
	sessao.config.semente = 21
	sessao.config.so_bots = true
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	var lista: Array = m.resolver.participantes
	igual(lista.size(), 100, "cem participantes")
	var inicio := lista.map(func(c): return c.global_position)
	var dano := [0]      # lista: a função anônima recebe cópia de variáveis simples
	m.resolver.impacto.connect(func(_q, _a, d, _g): dano[0] += d)
	var t0 := Time.get_ticks_msec()
	await esperar_fisica(60 * 40)
	var andaram := 0
	for i in lista.size():
		if lista[i].global_position.distance_to(inicio[i]) > 5.0:
			andaram += 1
	certo(andaram >= 80, "a maioria anda (%d de 100)" % andaram)
	certo(dano[0] > 0, "houve luta (%d de dano)" % dano[0])
	var caidos := lista.filter(func(c): return not c.estado.vivo()).size()
	certo(caidos > 0, "alguém caiu em 40 s (%d)" % caidos)
	certo(lista.all(func(c): return absf(c.global_position.x) < 320 and absf(c.global_position.z) < 320 and c.global_position.y > -20), "ninguém caiu para fora do mapa")
	print("    100 bots, 40 s de jogo em %.1f s reais" % ((Time.get_ticks_msec() - t0) / 1000.0))
	m.queue_free()
	await arvore.process_frame
	await arvore.process_frame
