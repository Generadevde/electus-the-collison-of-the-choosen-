extends BaseTeste
## Modos de início da partida.


func _dist(semente: int, mapa := "map.vale") -> Inicios:
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var c := catalogo()
	return Inicios.criar(c, c.mapa(mapa), r)


func _conferir(d: Inicios, pts: Array, n: int, dist: float, msg: String) -> void:
	igual(pts.size(), n, msg + ": quantidade")
	for i in pts.size():
		if not d.livre(pts[i], 0.45):
			certo(false, msg + ": ponto bloqueado %s" % pts[i])
		for j in i:
			if pts[i].distance_to(pts[j]) < dist:
				certo(false, msg + ": %.1f m entre dois, mínimo %.1f" % [pts[i].distance_to(pts[j]), dist])


func test_aleatorio_mantem_distancia() -> void:
	for s in 10:
		var d := _dist(s)
		_conferir(d, d.aleatorio(16), 16, d.distancia_minima(16) * 0.7, "vale")
		var p := _dist(s, "map.patio")
		_conferir(p, p.aleatorio(8), 8, p.distancia_minima(8) * 0.5, "pátio")


func test_livre_afasta_os_outros() -> void:
	var d := _dist(3)
	var eu := d.livre_perto(Vector2(20, 30))
	for p in d.aleatorio(15, [eu]):
		certo(p.distance_to(eu) >= d.distancia_minima(16) * 0.6, "adversário a %.0f m" % p.distance_to(eu))


func test_centralizado_faz_roda_com_equipamento() -> void:
	for s in 5:
		var d := _dist(s)
		var c := d.centro_aberto(d.raio_centralizado(12))
		var pts := d.centralizado(12, c)
		_conferir(d, pts, 12, 1.5, "roda")
		for p in pts:
			perto(p.distance_to(c), d.raio_centralizado(12), 5.0, "distância ao centro")
		certo(d.equipamento(12, c).size() >= 20, "centro cheio de equipamento")


func test_equipes_juntas_e_separadas() -> void:
	var d := _dist(2)
	var times := [0, 1, 0, 1, 0, 1, 0, 1]
	var pts := d.equipes(times)
	_conferir(d, pts, 8, 2.0, "equipes")
	for i in 8:
		for j in i:
			var x: float = pts[i].distance_to(pts[j])
			certo(x < 20.0 if times[i] == times[j] else x > 120.0, "distância %d-%d: %.0f m" % [i, j, x])


func test_queda_aerea_pousa_e_libera() -> void:
	var sessao := arvore.root.get_node("Sessao")
	sessao.config = sessao.battle_royale(7, "difficulty.normal", false)
	sessao.config.inicio = "queda"
	sessao.config.so_bots = true
	sessao.config.semente = 2
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(5)
	var ps: Array = m.resolver.participantes
	certo(ps.all(func(c): return c.estado.planando and c.global_position.y > 50.0), "todos começam no céu")
	certo(not ps[0].estado.atacar(Vector3.FORWARD), "não ataca durante a queda")
	await esperar_fisica(60 * 11)
	certo(ps.all(func(c): return not c.estado.planando), "todos pousaram em 11 s")
	var longe := 0.0
	for a in ps:
		for b in ps:
			longe = maxf(longe, Regras.distancia_h(a.global_position, b.global_position))
	certo(longe > 40.0, "escolheram lugares diferentes (%.0f m)" % longe)
	m.queue_free()
	sessao.config = sessao.PADRAO.duplicate()
	await arvore.process_frame


func test_modo_livre_espera_a_escolha() -> void:
	var sessao := arvore.root.get_node("Sessao")
	sessao.config = sessao.battle_royale(3, "difficulty.facil", false)
	sessao.config.inicio = "livre"
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	igual(m.resolver.participantes.size(), 0, "ninguém entra antes da escolha")
	m.partida.comecar_em(Vector2(20, 60))
	await esperar_fisica(2)
	certo(Regras.distancia_h(m.partida.jogador.global_position, Vector3(20, 0, 60)) < 0.5, "jogador nasce onde escolheu")
	m.queue_free()
	sessao.config = sessao.PADRAO.duplicate()
	await arvore.process_frame
