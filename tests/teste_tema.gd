extends BaseTeste
## Temas: filtro de armas e loot, mesma geometria, mesma arma nos dois e armas de energia pelas regras comuns.


func test_tema_filtra_loot_e_soma_no_misto() -> void:
	var cat := catalogo()
	var refs := func(t: String) -> Array: return Tema.criar(cat, t).tabela("loot.comum").entries.map(func(e): return e.ref)
	certo(refs.call("theme.medieval").has("weapon.espada") and not refs.call("theme.medieval").has("weapon.rifle"), "medieval sem energia")
	certo(refs.call("theme.futurista").has("weapon.rifle") and not refs.call("theme.futurista").has("weapon.espada"), "futurista sem espada")
	igual(refs.call("theme.misto").size(), refs.call("theme.medieval").size() + refs.call("theme.futurista").size(), "misto soma")
	for t in ["theme.medieval", "theme.futurista", "theme.misto"]:
		var tema := Tema.criar(cat, t)
		for tabela in cat.lista("loot_tables"):
			for e in tema.tabela(tabela.id).entries:
				if e.ref.begins_with("weapon.") and not tabela.id.begins_with("loot.f_"):
					certo(tema.armas.has(e.ref), "%s: %s pertence ao tema" % [t, e.ref])
		for p in tema.personagens:
			certo(Aparencia.PERSONAGENS.has(p), "personagem %s" % p)


func test_arma_inicial_troca_pelo_tipo() -> void:
	var t := Tema.criar(catalogo(), "theme.futurista")
	igual([t.arma("weapon.espada"), t.arma("weapon.besta"), t.arma("weapon.adaga")], ["weapon.feixe", "weapon.rifle", "weapon.adaga"], "equivalentes")
	igual(Tema.criar(catalogo(), "theme.misto").arma("weapon.espada"), "weapon.espada", "misto aceita tudo")


func test_mesma_geometria_em_qualquer_tema() -> void:
	var n := []
	for t in ["theme.medieval", "theme.futurista"]:
		var a := Arena.new()
		arvore.root.add_child(a)
		a.montar(catalogo().mapa("map.estacao"), Tema.criar(catalogo(), t))
		await a.navegacao_pronta()
		n.append(a.find_children("*", "CollisionShape3D", true, false).map(func(c): return [c.global_position, c.shape.size]))
		igual(Array(a.inalcancaveis()), [], "tudo se alcança a pé")
		a.free()
	igual(n[0], n[1], "colisores idênticos")


func test_toda_peca_existe_nas_duas_peles() -> void:
	for m in catalogo().lista("modules"):
		for pele in ["medieval", "futurista"]:
			var ps := Aparencia.pecas(m.id, pele, Vector2.ZERO)
			certo(not ps.is_empty() and ResourceLoader.exists(ps[0][0]), "%s em %s" % [m.id, pele])


func _com_feixe() -> Dictionary:
	var p := participante(Vector3.ZERO, Vector3.FORWARD)
	p.estado.armas[0] = catalogo().arma("weapon.feixe")
	return p


func test_feixe_e_adaga_usam_as_mesmas_regras() -> void:
	var feixe := catalogo().arma("weapon.feixe")
	var a := _com_feixe()
	var longe := participante(Vector3(0, 0, -5.8), Vector3.BACK)
	var lado := participante(Vector3(2.0, 0, -4.0), Vector3.BACK)
	var r := golpe([a, longe, lado])
	igual([r.size(), r[0].dano if not r.is_empty() else 0], [1, int(feixe.damage)], "acerta em linha e não ao lado")
	a = _com_feixe()
	igual(golpe([a, participante(Vector3(0, 0, -6.2), Vector3.BACK)]).size(), 0, "fora do alcance")


func test_partidas_terminam_nos_tres_temas() -> void:
	var s := arvore.root.get_node("Sessao")
	for t in ["theme.futurista", "theme.misto", "theme.medieval"]:
		s.config = s.de_modo(catalogo().item("mode.battle_royale"))
		s.config.merge({"so_bots": true, "semente": 3, "participantes": 8, "mapa": "map.estacao", "tema": t}, true)
		var m: Node = load("res://scenes/Main.tscn").instantiate()
		arvore.root.add_child(m)
		var usadas := {}
		m.resolver.impacto.connect(func(q, _b, _d, _g): if q: usadas[q.estado.arma_atual().id] = true)
		var n := 0
		while not m.partida.terminou and n < 60 * 300:
			await arvore.physics_frame
			n += 1
		certo(m.partida.terminou, "%s termina (%d s)" % [t, n / 60])
		if t == "theme.futurista":
			certo(usadas.has("weapon.rifle") or usadas.has("weapon.feixe"), "armas de energia usadas: %s" % [usadas.keys()])
			certo(not usadas.has("weapon.espada"), "nenhuma espada")
		m.queue_free()
		await arvore.process_frame
		await arvore.process_frame
	s.config = s.PADRAO.duplicate()
