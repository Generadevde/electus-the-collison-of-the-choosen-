extends BaseTeste
## Forja: sorteio, números dentro dos limites, modos, pente, passivas, ativas e armaduras.


var _guardado: Catalogo


func _c() -> Catalogo:
	if _guardado == null:
		_guardado = catalogo()
	return _guardado


func _cat() -> Dictionary:
	return _c().dados


func _peca(tema: String, familia: String, rar := "comum", semente := 1) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = semente
	return Forja.sortear(r, tema, {"family": familia, "rarity": rar})


func test_sorteio_valido_variado_e_no_esquema() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var vistos := {}
	var raridades := {}
	var ruins := []
	var armas := []
	for k in 900:
		var t: String = ["theme.medieval", "theme.contemporaneo", "theme.futurista"][k % 3]
		var it := Forja.sortear(r, t, {"group": "armadura"} if k % 5 == 0 else {})
		if Forja.problema(it) != "":
			ruins.append(Forja.problema(it))
		vistos[JSON.stringify(it.parts)] = true
		raridades[it.rarity] = raridades.get(it.rarity, 0) + 1
		certo(Forja.preco(it) > 0, "tem preço")
		if Forja.e_arma(it):
			armas.append(it)
		else:
			var v := Forja.vestir(it)
			certo(not v.is_empty(), "%s dá alguma coisa" % it.name)
	igual(ruins, [], "peças válidas")
	certo(vistos.size() > 800, "quase nunca se repete: %d de 900" % vistos.size())
	igual(raridades.size(), 5, "as cinco raridades saem")
	certo(raridades.comum > raridades.rara and raridades.rara > raridades.lendaria, "lendária é rara")
	var d: Dictionary = _cat().duplicate(true)
	for i in mini(armas.size(), 300):
		d.weapons.append(Forja.arma(armas[i], _cat()))
	igual(Array(Catalogo.de_dicionario(d).erros), [], "o catálogo aceita as armas forjadas")


## Nenhuma combinação pode dominar: dano por segundo numa faixa curta, em qualquer modo.
func test_equilibrio() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var fora := []
	for k in 1500:
		var it := Forja.sortear(r, ["theme.medieval", "theme.contemporaneo", "theme.futurista"][k % 3])
		var f := Forja.familia(it.family)
		var a := Forja.arma(it, _cat())
		var alvo: float = f.get("dps", 0.0)
		if alvo == 0.0:
			alvo = EdicaoArma.dps(_c().arma(f.base))
		for q in a.get("modes", []).size() + 1:
			var m := Forja.no_modo(a, q)
			var x := Forja.dps(m) / alvo
			# Golpe lento pode parecer forte só por arredondar o dano: folga maior nas automáticas.
			if x > 1.6 or q == 0 and (x < 0.66 or x > 1.3):
				fora.append("%s modo %s %.2f dano %s" % [it.name, m.get("mode", "-"), x, m.damage])
	igual(fora.slice(0, 8), [], "%d fora da faixa" % fora.size())


func test_pente_recarga_e_automatica() -> void:
	var it := _peca("theme.contemporaneo", "fuzil")
	it.parts.corpo_f = "fuzil@vespa"
	it.parts.pente = "curto@vespa"
	var a := Forja.arma(it, _cat())
	certo(a.auto, "fuzil é automático")
	var e := EstadoCombate.new({"hp": 100, "speed_mps": 5.0, "weapons": []}, _c())
	e.armas[0] = a
	var i := Intencao.new()
	i.atacando = true
	var n := 0
	var passos := 0
	while e.recarga_arma[0] == 0.0 and passos < 3000:
		e.aplicar(i, Vector3.FORWARD)
		e.avancar(1.0 / 60.0)
		n += e.tiros
		passos += 1
	igual(n, int(a.mag), "gasta o pente inteiro")
	perto(passos / 60.0, Forja._ciclo(a) * a.mag, Forja._ciclo(a) * a.mag * 0.35 + 0.3, "no ritmo da arma")
	var t := 0.0
	while e.pente[0] == 0 and t < 6.0:
		e.avancar(1.0 / 60.0)
		t += 1.0 / 60.0
	perto(t, a.reload_s, 0.1, "recarrega no tempo dito")
	it.parts.corpo_f = "bullpup@norte"
	a = Forja.arma(it, _cat())
	e.armas[0] = a.merged({"id": "weapon.outra"}, true)
	e.fase = EstadoCombate.Fase.LIVRE
	e.avancar(1.0 / 60.0)
	i = Intencao.new()
	i.atacar = true
	e.aplicar(i, Vector3.FORWARD)
	n = 0
	for k in 60:
		e.avancar(1.0 / 60.0)
		n += e.tiros
	igual(n, 3, "carabina solta três")


func test_modos_trocam_o_uso() -> void:
	var it := _peca("theme.contemporaneo", "fuzil")
	it.parts.corpo_f = "ferrolho@norte"
	it.parts.acess = "baioneta@norte"
	var e := EstadoCombate.new({"hp": 100, "speed_mps": 5.0, "weapons": []}, _c())
	e.armas[0] = Forja.arma(it, _cat())
	e.avancar(0.016)
	certo(e.a_distancia(), "rifle atira")
	certo(e.trocar_modo() and not e.a_distancia(), "baioneta é corpo a corpo")
	certo(e.trocar_modo() and e.a_distancia(), "e volta")
	certo(not EstadoCombate.new({"hp": 100, "speed_mps": 5.0, "weapons": ["weapon.espada"]}, _c()).trocar_modo(), "arma simples não tem modos")


func test_armadura() -> void:
	var l := ["elmo", "peitoral", "botas", "reliquia"].map(func(f): return _peca("theme.medieval", f, "epica", 5))
	var s := Forja.somar(l)
	var e := EstadoCombate.new({"hp": 100, "speed_mps": 5.0, "weapons": ["weapon.espada"], "gear": l}, _c())
	igual(e.protecao, int(s.prot), "entra com a proteção das peças")
	certo(s.prot <= Forja.TETOS.prot and s.prot > 10, "proteção %s" % s.prot)
	igual(e.passivas_traje.size(), 4, "uma passiva por peça épica")
	e.passivas_traje = ["segunda"]
	e.protecao = 0
	e.receber_dano(500)
	certo(e.vida == 1 and e.escudo > 0, "segunda chance")
	e.receber_dano(500)
	igual(e.vida, 0, "uma vez só")


func _cena() -> Node:
	var s := arvore.root.get_node("Sessao")
	s.config = s.treino()
	s.config.magias = true
	var m: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	for i in 4:
		m.resolver.participantes[i].controlador = null
		if i > 0:
			m.resolver.participantes[i].estado.equipar_magias([])  # sem magia automática sorteada no alvo
		m.resolver.participantes[i].global_position = Vector3(-18 + i * 12, 0, -20)
	return m


func test_passivas_e_ativa_em_jogo() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	var e: EstadoCombate = p[0].estado
	var x: EstadoCombate = p[1].estado
	var it := _peca("theme.medieval", "lamina", "lendaria")
	for teste in [["brasa", func(): return x.queima_s > 0.0], ["geada", func(): return x.lento_s > 0.0], ["embalo", func(): return e.embalo > 0.0], ["primeiro", func(): return 100 - x.vida - (50 - x.protecao) * 0 > 0]]:
		it.passive = teste[0]
		it.uid = teste[0]
		e.armas[0] = Forja.arma(it, _cat())
		x.vida = 100
		x.protecao = 0
		x.fase = EstadoCombate.Fase.LIVRE
		e.fase = EstadoCombate.Fase.LIVRE
		p[0].global_position = Vector3(0, 0, 14)
		p[1].global_position = Vector3(0, 0, 12.6)
		p[0].olhar_para(Vector3.FORWARD)
		e.atacar(Vector3.FORWARD)
		var achou := false
		for k in 70:
			await esperar_fisica(1)
			achou = achou or teste[1].call()
		certo(achou, "passiva " + teste[0])
	it.active = "repulsa"
	it.uid = "ativa"
	e.armas[0] = Forja.arma(it.merged({"active": "inverno"}, true), _cat())
	e.fase = EstadoCombate.Fase.LIVRE
	x.vida = 100
	p[1].global_position = Vector3(0, 0, 12)
	certo(e.usar_ativa(0), "lendária solta a ativa")
	await esperar_fisica(30)
	certo(x.vida < 100, "a ativa fere")
	igual(e.usar_ativa(0), false, "e tem recarga")
	var atirador := _peca("theme.contemporaneo", "pistola", "epica")
	atirador.passive = "perfurante"
	e.armas[0] = Forja.arma(atirador, _cat())
	e.fase = EstadoCombate.Fase.LIVRE
	x.vida = 100
	p[0].intencao.mira = Vector3.ZERO
	await esperar_fisica(2)
	p[0].olhar_para(Vector3.FORWARD)
	e.atacar(Vector3.FORWARD)
	await esperar_fisica(60)
	certo(x.vida < 100, "pistola forjada acerta")
	m.queue_free()
	s_padrao()
	await esperar_fisica(2)


func s_padrao() -> void:
	var s := arvore.root.get_node("Sessao")
	s.config = s.PADRAO.duplicate()


func test_saque_com_armas_forjadas_termina() -> void:
	var s := arvore.root.get_node("Sessao")
	s.config = s.battle_royale(8, "difficulty.normal", true, "map.vale")
	s.config.merge({"so_bots": true, "semente": 4, "forjadas": true, "magias": true, "tema": "theme.contemporaneo"}, true)
	var m: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(5)
	var f: Array = m.resolver.loot.itens.values().filter(func(i): return i.ref.begins_with("weapon.forja_"))
	certo(f.size() > 3, "há armas forjadas no chão: %d" % f.size())
	var usou := false
	for k in 60 * 60 * 6:
		await esperar_fisica(1)
		usou = usou or m.resolver.participantes.any(func(c): return c.estado.arma_atual().has("rarity") and c.estado.golpes > 0)
		if m.partida.terminou:
			break
	certo(m.partida.terminou, "a partida termina")
	certo(usou, "os bots usam")
	igual(Array(m.resolver.loot.auditar(m.resolver.participantes)), [], "nada duplicou")
	m.queue_free()
	arvore.root.get_node("Dados").recarregar()
	s_padrao()
	await esperar_fisica(2)


func _jornada() -> void:
	Jornada.pasta = "user://teste_forja"
	var k: Dictionary = Jornada.ofertas(7, 1)[0]
	Jornada.comecar(k, "Teste", "cavaleiro", 7, 1)
	Jornada.d.moedas = 100000


func test_modulos() -> void:
	var cat := _cat()
	var fz := _peca("theme.contemporaneo", "fuzil", "rara")
	fz.mods = []
	var a0 := Forja.arma(fz, cat)
	igual(Forja.encaixes(fz), 2, "rara tem dois encaixes")
	igual(Forja.encaixes(_peca("theme.medieval", "elmo", "lendaria")), 0, "armadura não leva módulo")
	# Todo módulo: válido na família certa, muda a ficha, custa, e a arma continua no esquema e no equilíbrio.
	for mo in Forja.dados().modules:
		for fam in ["fuzil", "lamina"]:
			var it := _peca("theme.contemporaneo" if fam == "fuzil" else "theme.medieval", fam, "rara", 3)
			it.mods = []
			var base := Forja.arma(it, cat)
			var p0 := Forja.preco(it)
			it.mods = [mo.id]
			var serve: bool = Forja.modulos_para(Forja.familia(fam)).has(mo)
			igual(Forja.problema(it) == "", serve, "%s em %s" % [mo.id, fam])
			if not serve:
				continue
			var a := Forja.arma(it, cat)
			certo(Forja.preco(it) > p0, "%s custa" % mo.id)
			certo(JSON.stringify(a) != JSON.stringify(base), "%s muda a arma" % mo.id)
			certo(Forja.dps(a) < Forja.dps(base) * 1.09 and Forja.dps(a) > Forja.dps(base) * 0.8, "%s em %s não desequilibra: %.1f contra %.1f" % [mo.id, fam, Forja.dps(a), Forja.dps(base)])
			certo(" ".join(Forja.ficha(it, cat)).contains(mo.name), "a ficha cita %s" % mo.name)
			var d := cat.duplicate(true)
			d.weapons.append(a)
			igual(Array(Catalogo.de_dicionario(d).erros), [], "%s no esquema" % mo.id)
	fz.mods = ["holografica", "pente_estendido"]
	var a1 := Forja.arma(fz, cat)
	certo(a1.mag > a0.mag and a1.spread_deg < a0.spread_deg and a1.reload_s > a0.reload_s, "mira e pente estendido valem juntos")
	certo(String(a1.build.parts.mira).begins_with("holo@"), "a mira holográfica aparece na arma")
	fz.mods = ["holografica", "holografica"]
	certo(Forja.problema(fz) != "", "o mesmo módulo duas vezes não vale")
	fz.mods = ["flamejante", "gelido"]
	certo(Forja.problema(fz) != "", "só um módulo de elemento")
	var comum := _peca("theme.contemporaneo", "fuzil", "comum")
	comum.mods = ["luneta", "silenciador"]
	certo(Forja.problema(comum) != "", "comum só tem um encaixe")
	# O sorteio às vezes já traz módulo, sempre válido.
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var com := 0
	for k in 300:
		var it := Forja.sortear(r, ["theme.medieval", "theme.contemporaneo", "theme.futurista"][k % 3], {}, 1.0)
		igual(Forja.problema(it), "", "sorteada válida")
		com += int(not it.mods.is_empty())
	certo(com > 20 and com < 200, "parte das armas sorteadas vem com módulo: %d de 300" % com)
	# Em luta: espada flamejante queima, com o jogador e com um bot igual.
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	var e: EstadoCombate = p[0].estado
	var x: EstadoCombate = p[1].estado
	for teste in [["flamejante", func(): return x.queima_s > 0.0], ["gelido", func(): return x.lento_s > 0.0]]:
		var esp := _peca("theme.medieval", "lamina", "rara")
		esp.mods = [teste[0]]
		esp.uid = teste[0]
		e.armas[0] = Forja.arma(esp, cat)
		x.vida = 100
		x.fase = EstadoCombate.Fase.LIVRE
		e.fase = EstadoCombate.Fase.LIVRE
		p[0].global_position = Vector3(0, 0, 14)
		p[1].global_position = Vector3(0, 0, 12.6)
		p[0].olhar_para(Vector3.FORWARD)
		e.atacar(Vector3.FORWARD)
		var achou := false
		for k in 70:
			await esperar_fisica(1)
			achou = achou or teste[1].call()
		certo(achou, "módulo %s em jogo" % teste[0])
	m.queue_free()
	await esperar_fisica(2)
	# Ferraria: precisa do projeto, paga, e desmontar ensina.
	_jornada()
	var t := Jornada.tema()
	var it := Forja.sortear(r, t, {"family": Forja.familias(t, ["corpo"])[0].id, "rarity": "comum"})
	for s in it.parts:
		it.parts[s] = Ferraria.conhecidos(s, t)[0]
	it.mods = ["contrapeso"]
	certo(Ferraria.forjar(it) != "", "sem projeto não instala")
	certo(Ferraria.projetos().any(func(q): return q.tipo == "modulo"), "a ferraria vende projetos de módulo")
	var proj: Dictionary = Ferraria.projetos().filter(func(q): return q.tipo == "modulo")[0]
	igual(Ferraria.comprar_projeto(proj), "", "compra o projeto")
	certo(Ferraria.tem_modulo(proj.id), "e passa a ter o módulo")
	Jornada.d.modulos.append("contrapeso")
	it.mods = []
	igual(Ferraria.forjar(it), "", "forja sem módulo")
	it.mods = ["contrapeso"]
	var moedas: int = Jornada.d.moedas
	certo(Ferraria.custo(it) >= int(Forja.dados().economy.module), "instalar depois custa o módulo e a mão de obra")
	igual(Ferraria.forjar(it), "", "instala")
	certo(int(Jornada.d.moedas) < moedas, "e paga")
	var achada := Forja.sortear(r, t, {"family": it.family, "rarity": "comum"})
	achada.mods = ["gume_longo"]
	Ferraria._guardar(achada)
	certo(Ferraria.novidades(achada).has("Gume longo"), "arma achada mostra o módulo novo")
	igual(Ferraria.desmontar(achada), "", "desmonta")
	certo(Ferraria.tem_modulo("gume_longo"), "desmontar ensina o módulo")


func test_ferraria() -> void:
	_jornada()
	var d := Jornada.d
	var t := Jornada.tema()
	for f in Forja.familias(t):
		for s in f.slots:
			certo(not Ferraria.conhecidos(s, t).is_empty(), "sabe o básico de %s" % s)
	var r := RandomNumberGenerator.new()
	var it := Forja.sortear(r, t, {"family": "lamina", "rarity": "comum"})
	for s in it.parts:
		it.parts[s] = Ferraria.conhecidos(s, t)[0]
	it.mods = []
	it.name = Forja.nome(it)
	var m: int = d.moedas
	igual(Ferraria.forjar(it), "", "forja")
	igual(int(d.moedas), m - Forja.preco(it), "paga o preço")
	certo(d.armas.has(Ferraria.ref(it)) and Jornada.arma_serve(Ferraria.ref(it)), "arma na mochila")
	igual(Ferraria.custo(it), 0, "nada mudou, nada custa")
	var caro := it.duplicate(true)
	caro.rarity = "lendaria"
	caro.passive = "brasa"
	caro.active = "inverno"
	certo(Ferraria.forjar(caro) != "", "lendária pede fama e projeto")
	d.fama = 10000
	certo(Ferraria.forjar(caro) != "", "ainda faltam as habilidades")
	d.habilidades = ["brasa", "inverno"]
	m = d.moedas
	igual(Ferraria.forjar(caro), "", "melhora a peça")
	igual(int(d.moedas), m - (Forja.preco(caro) - Forja.preco(it)) - int(Forja.dados().economy.edit_fee), "paga a diferença")
	igual(d.forjados.size(), 1, "é a mesma peça")
	var novo: Dictionary = Ferraria.estoque()[0]
	var antes: int = Ferraria.descobertas(t)[0]
	var ensina := Ferraria.novidades(novo).size()
	igual(Ferraria.comprar(novo), "", "compra")
	certo(not Ferraria.estoque().any(func(i): return i.uid == novo.uid), "sai do estoque")
	igual(Ferraria.desmontar(novo), "", "desmonta")
	certo(ensina == 0 or Ferraria.descobertas(t)[0] > antes or novo.passive != "", "ensina os componentes")
	var ps := Ferraria.projetos()
	igual(Ferraria.comprar_projeto(ps[0]), "", "compra projeto")
	igual(Ferraria.projetos().size(), ps.size() - 1, "projeto aprendido some da loja")
	var elmo: Dictionary = Ferraria.estoque().filter(func(i): return not Forja.e_arma(i))[0]
	Ferraria.comprar(elmo)
	igual(Ferraria.traje(t).size(), 1, "armadura comprada já fica vestida")
	igual(Ferraria.traje("theme.outro").size(), 0, "e só vale no tema dela")
	# Comprar e vender nunca dá lucro.
	certo(Ferraria.preco_venda(caro) < Forja.preco(caro), "vender perde")
	igual(Ferraria.vender(caro), "", "vende")
	certo(Ferraria.item(caro.uid).is_empty() and not d.empunhadas.has(Ferraria.ref(caro)), "saiu de tudo")
	# Ida e volta do arquivo e jornada antiga.
	Jornada.salvar()
	Jornada.carregar()
	igual(Ferraria.traje(t).size(), 1, "guarda o que está vestido")
	for k in ["forjados", "vestidos", "componentes", "habilidades", "levados", "temas_forja"]:
		Jornada.d.erase(k)
	Jornada.salvar()
	certo(Jornada.carregar() and Jornada.d.has("forjados"), "jornada antiga continua valendo")
	Jornada.apagar()
	Jornada.pasta = "user://"


func test_luta_da_jornada_com_pecas() -> void:
	_jornada()
	var d := Jornada.d
	d.fama = 500
	var r := RandomNumberGenerator.new()
	for pede in [{"family": "lamina", "rarity": "lendaria"}, {"family": "elmo", "rarity": "epica"}]:
		Ferraria._guardar(Forja.sortear(r, Jornada.tema(), pede))
	d.empunhadas = [Ferraria.ref(d.forjados[0])]
	for x in [["duel", Jornada.rivais().filter(func(q): return Jornada.tema(Jornada.celula(q.cell)) == Jornada.tema())[0].id], ["bandits", ""]]:
		var l := Jornada.preparar_luta(x[0], x[1])
		igual(l.get("erro", ""), "", "a luta monta: " + x[0])
		if l.has("erro"):
			continue
		var eu: Dictionary = l.catalogo.ator("actor.jornada")
		certo(eu.weapons[0] == d.empunhadas[0] and eu.gear.size() == 1, "leva a arma e o elmo")
	var n: int = d.forjados.size()
	for k in 12:
		Jornada.abrir_luta("boss")
		Jornada.concluir(true, 80)
	certo(d.forjados.size() > n + 8, "chefes deixam peças: %d" % (d.forjados.size() - n))
	certo(d.forjados.size() <= int(Forja.dados().economy.max_items), "respeita o limite")
	var s := Jornada.preparar_salao("mode.duelo")
	igual(s.get("erro", ""), "", "salão monta")
	certo(s.catalogo.ator("actor.jornada").gear.is_empty(), "no salão ninguém leva peça forjada")
	arvore.root.get_node("Dados").recarregar()
	Jornada.apagar()
	Jornada.pasta = "user://"


## Arma de fogo: as duas mãos chegam à arma e o cano aponta para a frente, nos corpos de todos os esqueletos.
func test_maos_na_arma() -> void:
	for corpo in ["lutador", "androide", "feiticeira"]:
		for modelo in ["fuzil", "pistola", "martelo"]:
			var b := Aparencia.boneco(corpo, {}, {"id": "weapon." + modelo, "model": modelo, "kind": "projectile"})
			arvore.root.add_child(b)
			var q: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
			var pose: PoseArma = b.find_children("*", "PoseArma", true, false)[0]
			var medidas := []
			pose.modification_processed.connect(func():
				var arma := q.get_bone_global_pose(q.find_bone("handslot.r")) * pose.arma.transform
				medidas.assign([arma, q.get_bone_global_pose(q.find_bone("handslot.l")).origin]))
			for k in 8:
				await arvore.process_frame
			certo(not medidas.is_empty(), "%s com %s: a pose roda" % [corpo, modelo])
			if not medidas.is_empty():
				var t: Transform3D = medidas[0]
				if modelo == "martelo":
					var eixo := t.basis.y.normalized()
					var d: Vector3 = medidas[1] - t.origin
					certo((d - eixo * d.dot(eixo)).length() < 0.08, "%s: mão esquerda no cabo" % corpo)
				else:
					certo(t.basis.z.normalized().z > 0.97, "%s com %s: cano para a frente" % [corpo, modelo])
					certo((t * pose.apoio).distance_to(medidas[1]) < 0.3, "%s com %s: mão esquerda na arma" % [corpo, modelo])
			b.free()
