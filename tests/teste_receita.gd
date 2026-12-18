extends BaseTeste
## Magias por receita: composição, as dez formas e o efeito natural de cada elemento.


class Mira extends Node:
	var ponto := Vector3(0, 0.9, 10)
	var mover := Vector3.ZERO
	var segurar := false
	var atacar := false
	var guardar := false
	var olhar := Vector3.FORWARD
	func ler_intencao() -> Intencao:
		var i := Intencao.new()
		i.mira = ponto
		i.olhar = olhar
		i.mover = mover
		i.segurar = segurar
		i.guardar = guardar
		i.atacar = atacar
		atacar = false
		return i


func _cena() -> Node:
	var s := arvore.root.get_node("Sessao")
	s.config = s.treino()
	s.config.magias = true
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	_arrumar(m)
	await esperar_fisica(2)
	return m


func _arrumar(m: Node) -> void:
	m.resolver.campo.limpar()
	for i in 4:
		var c: Combatente = m.resolver.participantes[i]
		if not c.controlador is Mira:
			c.controlador = Mira.new()
			c.add_child(c.controlador)
		c.controlador.olhar = Vector3.FORWARD if i == 0 else Vector3.BACK
		c.reviver([Vector3(0, 0, 15), Vector3(0, 0, 11), Vector3(-18, 0, -18), Vector3(18, 0, -18)][i])
		c.estado.equipe = -1
		c.estado.equipar_magias([])
		c.olhar_para(c.controlador.olhar)


func _fechar(m: Node) -> void:
	var s := arvore.root.get_node("Sessao")
	s.config = s.PADRAO.duplicate()
	m.queue_free()
	await arvore.process_frame
	await arvore.process_frame


func _magia(el: String, forma: String, toque := "", forca := 0.5) -> Dictionary:
	var r := {"element": "element." + el, "form": "form." + forma, "touch": "touch." + toque if toque != "" else "", "power": forca}
	var m := {"id": "spell.t", "name": "T", "text": "", "recipe": r, "effects": [], "vfx": []}
	m.merge(Magia.compor(r, catalogo().dados.magic))
	return m


func _lancar(m: Node, magia: Dictionary, quadros := 60) -> void:
	var c: Combatente = m.resolver.participantes[0]
	c.estado.equipar_magias([magia])
	c.estado.recargas = [0.0, 0.0, 0.0]
	certo(c.estado.conjurar(0), "conjurou " + magia.recipe.form)
	await esperar_fisica(int(magia.cast_s * 60) + quadros)


func test_todas_as_receitas_sao_validas() -> void:
	var regras: Dictionary = catalogo().dados.magic
	var n := 0
	var d: Dictionary = catalogo().dados.duplicate(true)
	d.spells = d.spells.slice(0, 5)
	for el in regras.elements:
		for f in regras.forms:
			certo(el.names.has(f.operation), "nome de %s + %s" % [el.name, f.name])
			for t in [""] + f.touches:
				for p in [0.0, 1.0]:
					var r := {"element": el.id, "form": f.id, "touch": t, "power": p}
					var m := {"id": "spell.r%d" % n, "name": "x", "text": "", "recipe": r, "effects": [], "vfx": [], "balance": "equilibrado"}
					m.merge(Magia.compor(r, regras))
					n += 1
					if n % 13 == 0:
						d.spells.append(m)
					if m.cost > 100:
						certo(false, "custo impossível em " + str(r))
	igual(Array(Catalogo.de_dicionario(d).erros), [], "%d receitas" % n)
	for s in catalogo().lista("spells"):
		if s.has("recipe"):
			var puro: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Catalogo.CAMINHO_PADRAO)).spells.filter(func(x): return x.id == s.id)[0]
			perto(puro.cost, Magia.compor(s.recipe, regras).cost, 0.001, "número gravado em dia: " + s.id)


func test_receita_manda_nos_numeros() -> void:
	var d: Dictionary = catalogo().dados.duplicate(true)
	var m: Dictionary = d.spells.filter(func(x): return x.id == "spell.sopro_dragao")[0]
	m.cone.damage = 190
	m.cost = 1
	var c := Catalogo.de_dicionario(d)
	igual(c.item("spell.sopro_dragao").cone.damage, catalogo().item("spell.sopro_dragao").cone.damage, "dano forjado é refeito")
	m.balance = "livre"
	igual(Catalogo.de_dicionario(d).item("spell.sopro_dragao").cone.damage, 190.0, "no modo livre vale o que se pôs")
	m.recipe.touch = "touch.ricochetear"
	certo(not Catalogo.de_dicionario(d).valido(), "toque que não combina é recusado")


func test_dez_formas_ferem_ou_protegem() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	for f in [["projetil", 40], ["cone", 5], ["onda", 5], ["area", 60], ["parede", 60], ["avanco", 25], ["feixe", 60], ["chuva", 190]]:
		_arrumar(m)
		p[0].controlador.ponto = p[1].global_position + Vector3.UP * 0.9
		if f[0] == "onda":
			p[1].global_position = Vector3(0, 0, 13)
		await esperar_fisica(2)
		await _lancar(m, _magia("luz", f[0], "perseguir" if f[0] == "chuva" else ""), f[1])
		certo(p[1].estado.vida < 100, "%s feriu (vida %d)" % [f[0], p[1].estado.vida])
		igual(p[3].estado.vida, 100, "%s não fere longe" % f[0])
		certo(p[0].estado.vida == 100, "%s não fere quem lança" % f[0])
	_arrumar(m)
	p[0].controlador.ponto = Vector3(3, 0, 12)
	await _lancar(m, _magia("gelo", "armadilha"), 70)
	igual(m.resolver.campo.armadilhas.size(), 1, "armou")
	igual(p[1].estado.vida, 100, "não dispara sozinha")
	p[1].global_position = Vector3(3, 0, 12)
	await esperar_fisica(6)
	certo(p[1].estado.vida < 100 and m.resolver.campo.armadilhas.is_empty(), "pisou, estourou")
	_arrumar(m)
	p[1].global_position = Vector3(0, 0, 13.6)
	await _lancar(m, _magia("fogo", "escudo"), 3)
	certo(p[0].estado.escudo > 0, "escudo")
	p[1].estado.atacar(Vector3.BACK)
	await esperar_fisica(40)
	certo(p[1].estado.vida < 100 and p[1].estado.queima_s > 0.0, "quem bateu levou o troco em fogo")
	igual(p[0].estado.vida, 100, "o escudo segurou")
	await _fechar(m)


func test_efeito_de_cada_elemento() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	var alvo: EstadoCombate = p[1].estado
	await _lancar(m, _magia("fogo", "cone"), 3)
	var v := alvo.vida
	certo(alvo.queima_s > 0.0, "queima")
	await esperar_fisica(100)
	certo(alvo.vida < v, "dano aos poucos")
	_arrumar(m)
	await _lancar(m, _magia("gelo", "cone"), 3)
	certo(alvo.lento_s > 0.0 and alvo.congelado_s <= 0.0, "uma pancada só deixa lento")
	await _lancar(m, _magia("gelo", "cone"), 3)
	certo(alvo.congelado_s > 0.0, "a segunda congela")
	certo(not alvo.atacar(Vector3.BACK), "congelado não ataca")
	await esperar_fisica(90)
	await _lancar(m, _magia("gelo", "cone"), 3)
	await _lancar(m, _magia("gelo", "cone"), 3)
	igual(alvo.congelado_s, 0.0, "não congela de novo em seguida")
	_arrumar(m)
	p[2].global_position = Vector3(3.5, 0, 9)
	await esperar_fisica(2)
	await _lancar(m, _magia("raio", "projetil"), 30)
	certo(p[2].estado.vida < 100, "saltou para o segundo")
	_arrumar(m)
	p[0].estado.vida = 50
	await _lancar(m, _magia("natureza", "cone"), 3)
	certo(alvo.preso_s > 0.0 and p[0].estado.vida > 50, "prende e cura")
	while alvo.empurrao_s > 0.0:
		await esperar_fisica(1)
	certo(alvo.preso_s > 0.0, "a prisão dura mais que o empurrão")
	igual(alvo.velocidade_desejada(Vector3.FORWARD), Vector3.ZERO, "preso não anda")
	certo(not alvo.esquivar(Vector3.LEFT), "nem esquiva")
	_arrumar(m)
	await _lancar(m, _magia("vento", "cone"), 20)
	certo(p[1].global_position.z < 9.8, "empurrou para trás: %.1f" % p[1].global_position.z)
	_arrumar(m)
	p[1].controlador.guardar = true
	await esperar_fisica(3)
	var t := _magia("terra", "cone")
	await _lancar(m, t, 1)
	igual(alvo.vida, 100 - int(t.cone.damage), "a guarda não segura a pedra")
	p[1].controlador.guardar = false
	_arrumar(m)
	await _lancar(m, _magia("luz", "cone"), 3)
	certo(p[0].estado.escudo > 0 and alvo.revelado_s > 0.0, "escudo e revelação")
	_arrumar(m)
	p[0].estado.vida = 50
	await _lancar(m, _magia("sombra", "cone"), 3)
	certo(p[0].estado.vida > 50 and alvo.cego_s > 0.0, "rouba vida e cega")
	await _fechar(m)


func test_parede_barra_tiro_e_quebra() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	p[1].global_position = Vector3(0, 0, 6)
	p[0].controlador.ponto = Vector3(0, 0, 11)
	await esperar_fisica(2)
	await _lancar(m, _magia("gelo", "parede"), 4)
	certo(not CombatResolver.tem_visao(p[0], p[1]), "tapa a visão")
	var w: Dictionary = m.resolver.campo.paredes[0]
	var hp: float = w.hp
	p[0].controlador.ponto = p[1].torso()
	m.resolver._disparar(p[0], catalogo().arma("weapon.besta"))
	await esperar_fisica(40)
	igual(p[1].estado.vida, 100, "a flecha parou na parede")
	certo(w.hp < hp, "e a feriu")
	p[0].global_position = Vector3(0, 0, 12.4)
	for i in 8:
		p[0].estado.atacar(Vector3.FORWARD)
		await esperar_fisica(70)
	certo(m.resolver.campo.paredes.is_empty() and CombatResolver.tem_visao(p[0], p[1]), "golpes derrubam")
	await _lancar(m, _magia("fogo", "parede"), 4)
	certo(CombatResolver.tem_visao(p[0], p[1]), "a de fogo não tapa")
	await _fechar(m)


func test_toques() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	p[1].global_position = Vector3(0, 0, -10)
	await esperar_fisica(2)
	await _lancar(m, _magia("luz", "projetil", "dividir"), 1)
	igual(m.resolver.projeteis.size(), 3, "três projéteis")
	_arrumar(m)
	p[1].global_position = Vector3(3.5, 0, 5)
	p[0].controlador.ponto = Vector3(0, 1.2, 0)
	await esperar_fisica(2)
	await _lancar(m, _magia("luz", "projetil", "perseguir", 0.0), 60)
	certo(p[1].estado.vida < 100, "curvou até o alvo")
	_arrumar(m)
	await _lancar(m, _magia("luz", "cone", "explodir"), 2)
	var v: int = p[1].estado.vida
	await esperar_fisica(45)
	certo(p[1].estado.vida < v, "segunda explosão")
	_arrumar(m)
	var c := _magia("luz", "cone", "carregar")
	p[0].controlador.segurar = true
	p[0].estado.equipar_magias([c])
	p[0].estado.conjurar(0)
	await esperar_fisica(int(c.cast_s * 60) + 20)
	igual(p[1].estado.vida, 100, "segurando, ainda não saiu")
	p[0].controlador.segurar = false
	await esperar_fisica(3)
	certo(100 - p[1].estado.vida > c.cone.damage, "saiu mais forte")
	await _fechar(m)


func test_arquivo_da_versao_12_ganha_as_receitas() -> void:
	var d: Dictionary = catalogo().dados.duplicate(true)
	d.schema_version = 12
	d.erase("magic")
	d.spells = d.spells.filter(func(x): return not x.has("recipe"))
	var c := Catalogo.de_dicionario(d)
	igual(Array(c.erros), [], "sem erros")
	certo(not c.item("spell.dreno").is_empty(), "ganhou as prontas")


func test_editor_por_receita() -> void:
	var e := EdicaoMagia.por_receita()
	igual(Array(Catalogo.de_dicionario(e.doc).erros), [], "nova é válida")
	e.receita("element", "element.gelo")
	igual(e.magia.name, "Lança de Gelo", "o nome acompanha")
	e.renomear("Minha lança")
	e.receita("touch", "touch.ricochetear")
	e.receita("form", "form.parede")
	igual([e.magia.name, e.magia.recipe.touch], ["Minha lança", ""], "nome do jogador fica; toque que não combina sai")
	for i in 20:
		e.sortear()
		igual(Array(Catalogo.de_dicionario(e.doc).erros), [], "sorteada: " + str(e.magia.recipe))


func test_paralisar() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	var alvo: EstadoCombate = p[1].estado
	await _lancar(m, _magia("luz", "cone", "paralisar"), 3)
	certo(alvo.congelado_s > 0.0 and alvo.paralisado_cor != "", "parou")
	certo(not alvo.atacar(Vector3.BACK), "não ataca")
	await esperar_fisica(70)
	await _lancar(m, _magia("gelo", "cone", "paralisar"), 3)
	igual(alvo.congelado_s, 0.0, "imune logo depois, mesmo com gelo")
	_arrumar(m)
	await _lancar(m, _magia("gelo", "cone", "paralisar"), 3)
	certo(alvo.congelado_s > 0.0 and alvo.paralisado_cor == "", "gelo congela na primeira")
	_arrumar(m)
	await _lancar(m, _magia("fogo", "cone", "paralisar"), 3)
	certo(alvo.congelado_s > 0.0 and alvo.queima_s > 0.0, "fogo paralisa e queima")
	await _fechar(m)


func test_torreta_atira_e_apanha() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	var aj: Ajudantes = m.resolver.campo.ajudas
	p[0].controlador.ponto = Vector3(2.5, 0, 14)
	await _lancar(m, _magia("luz", "torreta"), 5)
	igual(aj.lista.size(), 1, "plantou")
	igual(m.resolver.participantes.size(), 4, "não vira participante")
	await esperar_fisica(150)
	certo(p[1].estado.vida < 100, "atirou sozinha")
	igual(p[0].estado.vida, 100, "não fere o dono")
	p[0].estado.recargas = [0.0, 0.0, 0.0]
	p[0].estado.energia = 100.0
	await _lancar(m, _magia("gelo", "torreta"), 5)
	igual(aj.lista.size(), 1, "a nova toma o lugar da velha")
	var a: Dictionary = aj.lista[0]
	p[1].global_position = a.pos + Vector3(0, 0, -1.5)
	p[1].olhar_para(Vector3.BACK)
	p[1].estado.congelado_s = 0.0
	var hp: float = a.hp
	p[1].estado.atacar(Vector3.BACK)
	await esperar_fisica(40)
	certo(a.hp < hp, "golpe do inimigo fere a torreta")
	p[0].estado.morrer()
	await esperar_fisica(3)
	igual(aj.lista.size(), 0, "some com o dono")
	await _fechar(m)


func test_criatura_persegue_e_some() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	var aj: Ajudantes = m.resolver.campo.ajudas
	p[1].global_position = Vector3(0, 0, 7)
	await esperar_fisica(2)
	await _lancar(m, _magia("sombra", "invocacao", "dividir"), 2)
	igual(aj.lista.size(), 3, "três menores")
	await esperar_fisica(240)
	certo(p[1].estado.vida < 100, "correu até o inimigo e bateu")
	for a in aj.lista:
		a.resta = 0.01
	await esperar_fisica(3)
	igual(aj.lista.size(), 0, "o tempo acaba")
	await _fechar(m)


func test_bonus_de_torre_e_passiva() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	var e: EstadoCombate = p[0].estado
	p[0].controlador.ponto = Vector3(2, 0, 14)
	await _lancar(m, _magia("vento", "torre"), 3)
	certo(e.velocidade_desejada(Vector3.FORWARD).length() > e.velocidade, "mais rápido perto da torre")
	certo(p[1].estado.bonus.is_empty(), "inimigo não ganha")
	p[0].global_position = Vector3(0, 0, 0)
	await esperar_fisica(2)
	certo(e.bonus.is_empty(), "longe dela, nada")
	for x in [["fogo", "damage_pct"], ["gelo", "resist_pct"], ["raio", "recharge_pct"], ["terra", "steady_pct"], ["sombra", "steal_pct"]]:
		e.equipar_magias([_magia(x[0], "passiva")])
		await esperar_fisica(2)
		certo(e.bonus.is_empty(), "desligada não vale")
		certo(e.conjurar(0), "liga")
		await esperar_fisica(2)
		certo(e.bonus.get(x[1], 0.0) > 0.0, "passiva de " + x[0])
	var antes: float = e.energia
	await esperar_fisica(60)
	perto(antes - e.energia, e.magias[0].passive.drain_ps, 0.3, "gasta por segundo")
	e.energia = 0.5
	await esperar_fisica(60)
	certo(not e.ligadas[0], "sem energia, desliga")
	await esperar_fisica(60)
	certo(e.energia > 1.0, "desligada, a energia volta")
	e.equipar_magias([_magia("natureza", "passiva")])
	e.conjurar(0)
	e.vida = 50
	await esperar_fisica(150)
	certo(e.vida > 50, "recupera vida")
	e.equipar_magias([_magia("luz", "passiva")])
	e.conjurar(0)
	await esperar_fisica(3)
	certo(e.escudo > 0, "escudo de tempos em tempos")
	_arrumar(m)
	e.equipar_magias([_magia("fogo", "passiva", "", 1.0)])
	e.conjurar(0)
	await esperar_fisica(2)
	var i := [{"atacante": 0, "alvo": 1, "dano": 50}]
	m.resolver.campo.ajudas.pesar(i, m.resolver.participantes)
	igual(i[0].dano, roundi(50 * (1.0 + e.bonus.damage_pct / 100.0)), "dano a mais")
	certo(i[0].dano > 55, "bônus que se nota")
	await _fechar(m)


func test_automatica() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	var mg := _magia("luz", "projetil", "automatica")
	p[1].global_position = Vector3(0, 0, 21)  # atrás
	p[0].estado.equipar_magias([mg])
	await esperar_fisica(20)
	igual(p[0].estado.recargas[0], 0.0, "não sai para trás")
	p[1].global_position = Vector3(0, 0, 8)
	await esperar_fisica(50)
	certo(p[0].estado.recargas[0] > 0.0 and p[1].estado.vida < 100, "saiu sozinha e acertou")
	igual(p[0].estado.fase, EstadoCombate.Fase.LIVRE, "sem prender quem lança")
	certo(mg.cooldown_s > _magia("luz", "projetil").cooldown_s, "recarga maior")
	await _fechar(m)


## Mistura: os dois efeitos acontecem, mais fracos; pares especiais têm nome, cor e regra própria; custa mais energia.
func test_mistura_de_elementos() -> void:
	var mg: Dictionary = catalogo().dados.magic
	var puro := Magia.elemento_de({"element": "element.fogo"}, mg)
	var misto := Magia.elemento_de({"element": "element.fogo", "element2": "element.sombra"}, mg)
	certo(misto.params.has("burn_s") and misto.params.has("steal_factor"), "fogo e sombra: queima e rouba vida")
	certo(misto.params.burn_s < puro.params.burn_s, "cada efeito fica mais fraco")
	igual(Magia.elemento_de({"element": "element.fogo", "element2": "element.fogo"}, mg), puro, "o mesmo elemento duas vezes não mistura")
	var magma := Magia.elemento_de({"element": "element.fogo", "element2": "element.terra"}, mg)
	igual(magma.name, "Magma", "fogo e terra viram magma")
	igual(Magia.elemento_de({"element": "element.terra", "element2": "element.fogo"}, mg).name, "Magma", "a ordem não muda o par")
	certo(magma.params.has("guard_break") and magma.params.burn_s > puro.params.burn_s, "magma queima mais e quebra a guarda")
	certo(not Magia.elemento_de({"element": "element.fogo", "element2": "element.gelo"}, mg).params.has("wall_factor"), "o segundo elemento não traz a parede forte")
	var rec := {"element": "element.fogo", "form": "form.projetil", "touch": "", "power": 0.4}
	var a := Magia.compor(rec, mg)
	var b := Magia.compor(rec.merged({"element2": "element.terra"}), mg)
	certo(b.cost > a.cost, "misturar custa mais energia")
	certo(b.color != a.color, "a mistura tem cor própria")
	for e1 in mg.elements:
		for e2 in mg.elements:
			for f in mg.forms:
				var m := {"id": "spell.t", "operation": f.operation, "recipe": {"element": e1.id, "element2": e2.id, "form": f.id, "touch": "", "power": 0.5}}
				if e1.id != e2.id:
					certo(Magia.problemas(m, mg).is_empty(), "%s + %s em %s é válida" % [e1.name, e2.name, f.name])
				m.merge(Magia.compor(m.recipe, mg))
				certo(m.has(f.operation) and m.cost > 0, "%s + %s em %s compõe" % [e1.name, e2.name, f.name])
	igual(catalogo().item("spell.magma").name, "Orbe de Magma", "magias prontas misturadas estão no catálogo")
