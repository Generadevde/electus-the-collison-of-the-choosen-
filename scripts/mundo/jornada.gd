class_name Jornada
extends RefCounted
## A jornada do jogador no mundo: peças de magia, moedas, fama, viagem, lojas, missões e o resultado das lutas.
## Só regras e gravação em user://jornada.json; a tela é mundo.gd. As funções de ação devolvem "" ou o motivo da recusa.

const VERSAO := 1
const GRUPOS := {"elements": "Elemento", "forms": "Forma", "touches": "Toque"}

static var pasta := "user://"
static var d := {}              ## a jornada em curso; vazio = nenhuma
static var _regras := {}
static var _celulas := {}


static func regras() -> Dictionary:
	if _regras.is_empty():
		_regras = JSON.parse_string(FileAccess.get_file_as_string("res://data/mundo.json"))
	return _regras


static func _magia_regras() -> Dictionary:
	return Magia._vigentes()


# --- Gravação ---

static func arquivo() -> String:
	return pasta.path_join("jornada.json")


static func _ler(c: String) -> Dictionary:
	if not FileAccess.file_exists(c):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(c)) != OK or not j.data is Dictionary:
		return {}
	for k in ["versao", "moedas", "fama", "dia", "pos", "pecas", "magias", "equipadas", "armas", "itens"]:
		if not j.data.has(k):
			return {}
	return j.data if int(j.data.versao) <= VERSAO else {}


static func carregar() -> bool:
	d = _ler(arquivo())
	if d.is_empty():
		d = _ler(arquivo() + ".bak")
	if d.is_empty():
		return false
	d.luta = {}  # o jogo fechou no meio de uma luta: ela não conta
	Ferraria.completar()
	return true


static func salvar() -> bool:
	if d.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(pasta)
	var tmp := arquivo() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null or not f.store_string(JSON.stringify(d, " ")):
		return false
	f.close()
	if _ler(tmp).is_empty():
		return false
	if not _ler(arquivo()).is_empty():
		DirAccess.copy_absolute(arquivo(), arquivo() + ".bak")
	return DirAccess.rename_absolute(tmp, arquivo()) == OK


## Só depois de o jogador confirmar. A cópia .bak sai junto.
static func apagar() -> void:
	d = {}
	for f in [arquivo(), arquivo() + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


# --- Começo ---

## Kits sorteados para escolher um. Todo kit tem uma forma de ataque e um toque que serve em alguma das formas.
static func celulas(tamanho := -1) -> Array:
	var t: int = tamanho if tamanho >= 0 else int(d.get("tamanho", 1))
	if not _celulas.has(t):
		_celulas[t] = regras().cells.filter(func(c): return int(c.size) <= t)
	return _celulas[t]


## Cidade onde começa quem tem este elemento; se o mundo não tiver uma, qualquer cidade aberta.
static func _casa_de(elemento: String, tamanho: int) -> Dictionary:
	var cidades := celulas(tamanho).filter(func(c): return c.places.has("cidade") and int(c.fame) == 0)
	var certas := cidades.filter(func(c): return bioma(c).element == elemento)
	return certas[0] if not certas.is_empty() else cidades[absi(hash(elemento)) % cidades.size()]


static func ofertas(semente: int, tamanho := 1) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var s: Dictionary = regras().start
	var mg := _magia_regras()
	var els := _embaralhar(mg.elements.map(func(x): return x.id), r)
	var lista := []
	for k in int(s.offers):
		var meus := [els[k]]
		meus.append(_embaralhar(els.filter(func(x): return x != els[k]), r)[0])
		var ataque: String = s.attack_forms[r.randi() % s.attack_forms.size()]
		var formas := [ataque] + _embaralhar(mg.forms.map(func(x): return x.id).filter(func(x): return x != ataque), r).slice(0, int(s.forms) - 1)
		var servem := {}
		for f in formas:
			for t in Magia.achar(mg, "forms", f).touches:
				servem[t] = true
		lista.append({"elements": meus, "forms": formas, "touches": _embaralhar(servem.keys(), r).slice(0, int(s.touches)), "cell": _casa_de(meus[0], tamanho).pos, "weapon": ""})
		var armas: Array = s.weapons[bioma(celula(lista[-1].cell, tamanho)).theme]
		lista[-1].weapon = armas[r.randi() % armas.size()]
	return lista


static func _embaralhar(l: Array, r: RandomNumberGenerator) -> Array:
	l = l.duplicate()
	for i in range(l.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var x: Variant = l[i]
		l[i] = l[j]
		l[j] = x
	return l


static func comecar(kit: Dictionary, nome: String, modelo: String, semente: int, tamanho := 1) -> void:
	var s: Dictionary = regras().start
	d = {"versao": VERSAO, "nome": nome if nome.strip_edges() != "" else "Viajante", "modelo": modelo, "semente": semente, "moedas": int(s.coins), "fama": 0, "dia": 1, "passos": 0, "vida": 100, "armadura": 0,
		"pos": [int(kit.cell[0]), int(kit.cell[1])], "tamanho": tamanho, "vistos": {}, "pecas": {"elements": kit.elements.duplicate(), "forms": kit.forms.duplicate(), "touches": kit.touches.duplicate()},
		"magias": [], "equipadas": [0, 1, 2], "armas": [kit.weapon], "empunhadas": [kit.weapon], "itens": s.items.duplicate(), "rivais": {}, "missoes": [], "feitas": [], "chefes": [], "torneio": {}, "aliado": false,
		"comprados": {}, "evento": {}, "luta": {}}
	Ferraria.completar()
	for i in kit.forms.size():
		var rec := {"element": kit.elements[i % kit.elements.size()], "form": kit.forms[i], "touch": "", "power": s.power}
		d.magias.append({"nome": nome_da(rec), "recipe": rec})
	_revelar(d.pos)
	salvar()


static func nome_da(rec: Dictionary) -> String:
	var mg := _magia_regras()
	return Magia.elemento_de(rec, mg).names[Magia.achar(mg, "forms", rec.form).operation]


# --- Mapa ---

static func chave(p: Array) -> String:
	return "%d,%d" % [int(p[0]), int(p[1])]


static func celula(p: Array, tamanho := -1) -> Dictionary:
	for c in celulas(tamanho):
		if int(c.pos[0]) == int(p[0]) and int(c.pos[1]) == int(p[1]):
			return c
	return {}


static func aqui() -> Dictionary:
	return celula(d.pos)


static func bioma(c: Dictionary) -> Dictionary:
	for b in regras().biomes:
		if b.id == c.biome:
			return b
	return {}


## Regiões que encostam nesta (linhas ímpares ficam meia célula para a direita).
static func vizinhas(p: Array) -> Array:
	var c := int(p[0])
	var r := int(p[1])
	var k := r % 2
	var l := []
	for x in [[c - 1, r], [c + 1, r], [c - 1 + k, r - 1], [c + k, r - 1], [c - 1 + k, r + 1], [c + k, r + 1]]:
		if not celula(x).is_empty():
			l.append(celula(x))
	return l


## Tema da região: "theme.medieval", "theme.contemporaneo" ou "theme.futurista".
static func tema(c := {}) -> String:
	return bioma(c if not c.is_empty() else aqui()).theme


static func nome_tema(t: String) -> String:
	return _item(t).name


static func vista(p: Array) -> bool:
	return d.vistos.has(chave(p))


## Dados da região explorável: {map, points, gates}.
static func regiao(p: Array) -> Dictionary:
	return _regiao_de("%d_%d" % [int(p[0]), int(p[1])])


static func _regiao_de(nome: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/regioes/%s.json" % nome))


## Os saqueadores desta região já foram vencidos hoje?
static func limpo(p: Array) -> bool:
	return int(d.get("limpos", {}).get(chave(p), 0)) == int(d.dia)


static func _revelar(p: Array) -> void:
	d.vistos[chave(p)] = true
	for c in vizinhas(p):
		d.vistos[chave(c.pos)] = true


static func nivel_fama(f := -1) -> int:
	var n := 0
	var v: int = f if f >= 0 else int(d.fama)
	for i in regras().ranks.size():
		if v >= regras().ranks[i][0]:
			n = i
	return n


static func posto() -> String:
	return regras().ranks[nivel_fama()][1]


static func pode_ir(p: Array) -> String:
	var c := celula(p)
	if c.is_empty() or not vizinhas(d.pos).has(c):
		return "Fica longe: vá de região em região."
	if nivel_fama() < int(c.fame):
		return "Pede fama: %s." % regras().ranks[int(c.fame)][1]
	if not d.evento.is_empty():
		return "Resolva primeiro o que apareceu no caminho."
	return ""


static func viajar(p: Array) -> String:
	var e := pode_ir(p)
	if e != "":
		return e
	d.pos = [int(p[0]), int(p[1])]
	d.onde = []
	d.entrada = []
	_revelar(d.pos)
	Ferraria.completar()
	d.passos += 1
	if int(d.passos) % int(regras().steps_per_day) == 0:
		_novo_dia()
	for m in d.missoes:
		if m.tipo == "visitar" and chave(m.alvo) == chave(d.pos):
			m.feito = m.total
	if not aqui().places.has("cidade"):
		_sortear_evento()
	salvar()
	return ""


static func _novo_dia() -> void:
	d.dia += 1
	d.comprados = {}


static func _sorte(sal: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%d|%s" % [int(d.semente), int(d.dia), sal])
	return r


static func _sortear_evento() -> void:
	var e: Dictionary = regras().events
	var r := _sorte("evento%d" % int(d.passos))
	var x := r.randf()
	if x < e.ambush:
		d.evento = {"tipo": "emboscada"}
	elif x < e.ambush + e.merchant:
		var p := _peca_que_falta(r, "")
		if not p.is_empty():
			d.evento = {"tipo": "mercador", "grupo": p[0], "id": p[1], "preco": roundi(regras().prices[p[0]] * e.merchant_factor)}
	elif x < e.ambush + e.merchant + e.chest:
		d.evento = {"tipo": "bau", "moedas": r.randi_range(int(e.chest_coins[0]), int(e.chest_coins[1]))}


## Resolve o que apareceu na estrada. Lutar contra a emboscada passa por preparar_luta.
static func evento(aceita: bool) -> String:
	var e: Dictionary = d.evento
	match e.get("tipo", ""):
		"bau":
			d.moedas += int(e.moedas)
		"mercador" when aceita:
			if d.moedas < e.preco:
				return "Faltam moedas."
			d.moedas -= int(e.preco)
			d.pecas[e.grupo].append(e.id)
		"emboscada":
			var paga: int = mini(int(regras().prices.toll), int(d.moedas))
			d.moedas -= paga
	d.evento = {}
	salvar()
	return ""


# --- Peças de magia e lojas ---

static func nome_peca(grupo: String, id: String) -> String:
	return Magia.achar(_magia_regras(), grupo, id).get("name", id)


static func tem_peca(grupo: String, id: String) -> bool:
	return d.pecas[grupo].has(id)


static func _peca_que_falta(r: RandomNumberGenerator, so_grupo: String) -> Array:
	var l := []
	for g in GRUPOS:
		if so_grupo == "" or g == so_grupo:
			for x in _magia_regras()[g]:
				if not tem_peca(g, x.id):
					l.append([g, x.id])
	return l[r.randi() % l.size()] if not l.is_empty() else []


## O que a escola desta região ensina hoje: sempre o elemento local e mais cinco peças. [[grupo, id, preço]]
static func escola() -> Array:
	var r := _sorte("escola" + chave(d.pos))
	var p: Dictionary = regras().prices
	var local: String = bioma(aqui()).element
	var fator: float = 1.0 if aqui().places.has("laboratorio") else p.city_factor
	var l := [["elements", local, roundi(p.elements * p.local_factor * fator)]]
	for q in [["forms", 3], ["touches", 2]]:
		for x in _embaralhar(_magia_regras()[q[0]].map(func(y): return y.id), r).slice(0, q[1]):
			l.append([q[0], x, roundi(p[q[0]] * fator)])
	return l


static func comprar_peca(grupo: String, id: String) -> String:
	if tem_peca(grupo, id):
		return "Você já conhece."
	for x in escola():
		if x[0] == grupo and x[1] == id:
			if d.moedas < x[2]:
				return "Faltam %d moedas." % (x[2] - int(d.moedas))
			d.moedas -= x[2]
			d.pecas[grupo].append(id)
			salvar()
			return ""
	return "Hoje não ensinam isso aqui."


## Armas e itens à venda hoje nesta cidade: [[ref, preço]]
static func mercado() -> Array:
	var p: Dictionary = regras().prices
	var l := []
	for i in p.items:
		l.append([i, int(p.items[i])])
	for a in _embaralhar(p.weapons.keys().filter(func(w): return arma_serve(w)), _sorte("mercado" + chave(d.pos))).slice(0, 4):
		l.append([a, int(p.weapons[a])])
	return l


static func comprar(ref: String) -> String:
	for x in mercado():
		if x[0] != ref:
			continue
		if d.armas.has(ref):
			return "Você já tem essa arma."
		if d.itens.get(ref, 0) >= regras().max_item_stack and ref.begins_with("item."):
			return "Não cabe mais na bolsa."
		if d.moedas < x[1]:
			return "Faltam %d moedas." % (x[1] - int(d.moedas))
		d.moedas -= x[1]
		if ref.begins_with("weapon."):
			d.armas.append(ref)
			if d.empunhadas.size() < 2:
				d.empunhadas.append(ref)
		else:
			d.itens[ref] = int(d.itens.get(ref, 0)) + 1
		salvar()
		return ""
	return "Hoje não vendem isso aqui."


## Só se luta numa região com armas do tema dela.
static func arma_serve(ref: String, t := "") -> bool:
	if ref.begins_with("weapon.forja_"):
		return Ferraria.serve(Ferraria.da_arma(ref), t if t != "" else tema())
	return _item(t if t != "" else tema()).weapons.has(ref)


## Armas com que se entra numa luta aqui: as empunhadas que servem, outras da mochila ou uma emprestada.
static func armas_daqui(t := "") -> Array:
	var l: Array = d.empunhadas.filter(func(a): return arma_serve(a, t))
	for a in d.armas:
		if l.size() < 2 and arma_serve(a, t) and not l.has(a):
			l.append(a)
	return l if not l.is_empty() else [regras().start.weapons[t if t != "" else tema()][0]]


## Registro de uma arma do jogador, forjada ou comum.
static func arma(ref: String) -> Dictionary:
	var it := Ferraria.da_arma(ref)
	return _item(ref) if it.is_empty() else Forja.arma(it, (Engine.get_main_loop() as SceneTree).root.get_node("Dados").catalogo.dados)


static func vender_arma(ref: String) -> String:
	if ref.begins_with("weapon.forja_"):
		return Ferraria.vender(Ferraria.da_arma(ref))
	if not d.armas.has(ref):
		return "Você não tem essa arma."
	if d.armas.size() == 1:
		return "É a sua única arma."
	d.armas.erase(ref)
	d.empunhadas.erase(ref)
	if d.empunhadas.is_empty():
		d.empunhadas = [d.armas[0]]
	d.moedas += preco_venda(ref)
	salvar()
	return ""


static func preco_venda(ref: String) -> int:
	return roundi(regras().prices.weapons.get(ref, 0) * regras().prices.sell_factor)


static func empunhar(ref: String) -> void:
	if d.empunhadas.has(ref):
		if d.empunhadas.size() > 1:
			d.empunhadas.erase(ref)
	else:
		d.empunhadas = (d.empunhadas + [ref]).slice(-2)
	salvar()


## Próximo reforço da proteção: preço, ou 0 no máximo.
static func preco_armadura() -> int:
	var l: Array = regras().prices.armor
	return int(l[int(d.armadura)]) if int(d.armadura) < l.size() else 0


static func reforcar() -> String:
	var p := preco_armadura()
	if p == 0:
		return "Já está no máximo."
	if d.moedas < p:
		return "Faltam %d moedas." % (p - int(d.moedas))
	d.moedas -= p
	d.armadura += 1
	salvar()
	return ""


# --- Descanso, boatos, aliado e poção ---

static func descansar() -> String:
	var cidade: bool = aqui().places.has("cidade")
	if not cidade and not aqui().places.has("acampamento"):
		return "Aqui não dá para descansar."
	var p: int = int(regras().prices.rest) if cidade else 0
	if d.moedas < p:
		return "Faltam moedas."
	d.moedas -= p
	d.vida = 100 if cidade else mini(int(d.vida) + int(regras().camp_rest), 100)
	d.passos += int(regras().steps_per_day) - int(d.passos) % int(regras().steps_per_day)
	_novo_dia()
	salvar()
	return ""


## Revela uma região ainda coberta. Devolve o nome dela em `ouviu`.
static func boato(ouviu: Array) -> String:
	var l: Array = celulas().filter(func(c): return not vista(c.pos))
	if l.is_empty():
		return "Ninguém sabe de mais nada."
	if d.moedas < regras().prices.rumor:
		return "Faltam moedas."
	d.moedas -= int(regras().prices.rumor)
	var c: Dictionary = l[_sorte("boato%d" % d.vistos.size()).randi() % l.size()]
	d.vistos[chave(c.pos)] = true
	ouviu.append(c.name)
	salvar()
	return ""


static func contratar() -> String:
	if d.aliado:
		return "Alguém já está com você."
	if d.moedas < regras().prices.ally:
		return "Faltam moedas."
	d.moedas -= int(regras().prices.ally)
	d.aliado = true
	salvar()
	return ""


static func beber() -> String:
	if d.itens.get("item.pocao", 0) < 1:
		return "Sem poções."
	if d.vida >= 100:
		return "Você já está bem."
	d.itens["item.pocao"] -= 1
	d.vida = mini(int(d.vida) + int(_item("item.pocao").amount), 100)
	salvar()
	return ""


static func _item(id: String) -> Dictionary:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Dados").catalogo.item(id)


# --- Magias montadas ---

static func guardar_magia(nome: String, rec: Dictionary) -> String:
	for g in [["elements", "element"], ["forms", "form"], ["touches", "touch"]]:
		if rec[g[1]] != "" and not tem_peca(g[0], rec[g[1]]):
			return "Você ainda não conhece %s." % nome_peca(g[0], rec[g[1]])
	var nova := {"nome": nome, "recipe": rec.duplicate()}
	for i in d.magias.size():
		if d.magias[i].nome == nome:
			d.magias[i] = nova
			salvar()
			return ""
	if d.magias.size() >= int(regras().max_spells):
		return "O livro está cheio. Esqueça uma magia antes."
	d.magias.append(nova)
	salvar()
	return ""


static func equipar(espaco: int, i: int) -> void:
	var j: int = d.equipadas.map(func(x): return int(x)).find(i)
	if j >= 0:
		d.equipadas[j] = d.equipadas[espaco]
	d.equipadas[espaco] = i
	salvar()


static func esquecer(i: int) -> String:
	if d.equipadas.any(func(x): return int(x) == i):
		return "Tire-a das suas três antes."
	d.magias.remove_at(i)
	d.equipadas = d.equipadas.map(func(x): return int(x) - 1 if int(x) > i else int(x))
	salvar()
	return ""


# --- Rivais e missões ---

static func rival(id: String) -> Dictionary:
	for r in regras().rivals:
		if r.id == id:
			return r
	return {}


## Rivais que moram no mundo deste tamanho.
static func rivais() -> Array:
	return regras().rivals.filter(func(r): return not celula(r.cell).is_empty())


## Os rivais andam: a cada dia ficam em casa ou numa região vizinha dela.
static func onde(r: Dictionary) -> Array:
	var casa := celula(r.cell)
	var l := [casa] + vizinhas(r.cell).filter(func(c): return c.fame <= casa.fame and tema(c) == tema(casa))
	return l[_sorte("rival" + r.id).randi() % l.size()].pos


static func rivais_em(p: Array) -> Array:
	return rivais().filter(func(r): return chave(onde(r)) == chave(p))


## Quem perde para você treina e volta mais forte, até dois níveis.
static func nivel_rival(r: Dictionary) -> int:
	return int(r.level) + mini(int(d.rivais.get(r.id, {}).get("derrotas", 0)), 2)


static func fala(r: Dictionary) -> String:
	var h: Dictionary = d.rivais.get(r.id, {})
	if h.get("ultima", "") == "perdeu":
		return "Você venceu da última vez. Quero a revanche."
	if h.get("ultima", "") == "venceu":
		return "De novo? Espero que tenha treinado."
	return r.line


static func quadro() -> Array:
	var m: Dictionary = regras().missions
	var l := []
	var r := _sorte("quadro" + chave(d.pos))
	var longe: Array = celulas().filter(func(c): return c.fame <= nivel_fama() and chave(c.pos) != chave(d.pos))
	var outro: Dictionary = longe[r.randi() % longe.size()]
	var faceis := rivais().filter(func(x): return x.level <= nivel_fama() + 1)
	var rv: Dictionary = faceis[r.randi() % faceis.size()]
	var n := r.randi_range(1, 2)
	l.append({"id": "b%d%s" % [int(d.dia), chave(d.pos)], "tipo": "bandos", "total": n, "feito": 0, "texto": "Derrote %d bando%s de saqueadores." % [n, "s" if n > 1 else ""], "moedas": int(m.bandits * n + m.per_level * nivel_fama())})
	l.append({"id": "r%d%s" % [int(d.dia), rv.id], "tipo": "rival", "alvo": rv.id, "total": 1, "feito": 0, "texto": "Vença %s num desafio." % rv.name, "moedas": int(m.rival + m.per_level * nivel_rival(rv))})
	l.append({"id": "v%d%s" % [int(d.dia), chave(outro.pos)], "tipo": "visitar", "alvo": outro.pos, "total": 1, "feito": 0, "texto": "Leve uma carta até %s." % outro.name, "moedas": int(m.visit + m.per_level * int(outro.fame))})
	return l.slice(0, int(m.per_day)).filter(func(x): return not d.feitas.has(x.id) and not d.missoes.any(func(y): return y.id == x.id))


static func aceitar(m: Dictionary) -> String:
	if d.missoes.size() >= int(regras().missions.max):
		return "Você já tem missões demais."
	d.missoes.append(m.duplicate())
	if m.tipo == "visitar":
		d.vistos[chave(m.alvo)] = true
	salvar()
	return ""


static func receber(i: int) -> String:
	var m: Dictionary = d.missoes[i]
	if m.feito < m.total:
		return "Ainda não terminou."
	d.moedas += int(m.moedas)
	d.feitas = (d.feitas + [m.id]).slice(-60)
	d.missoes.remove_at(i)
	salvar()
	return ""


static func desistir_missao(i: int) -> void:
	d.missoes.remove_at(i)
	salvar()


# --- Lutas ---

static func premio(tipo: String, nivel: int) -> Dictionary:
	var r: Dictionary = regras().rewards[tipo]
	return {"moedas": int(r.coins + r.per_level * nivel), "fama": int(r.fame)}


static func nivel_aqui() -> int:
	return maxi(int(aqui().fame), nivel_fama() - 1)


static func entrar_torneio() -> String:
	if not aqui().places.has("estadio"):
		return "Não há estádio aqui."
	if d.moedas < regras().prices.tournament:
		return "Faltam moedas."
	d.moedas -= int(regras().prices.tournament)
	var l := _embaralhar(_do_tema(regras().rivals), _sorte("torneio%d" % int(d.moedas))).slice(0, 3)
	l.sort_custom(func(a, b): return a.level < b.level)
	d.torneio = {"cel": d.pos.duplicate(), "fase": 0, "rivais": l.map(func(x): return x.id)}
	salvar()
	return ""


static func _do_tema(l: Array) -> Array:
	return l.filter(func(r): return bioma(regras().cells.filter(func(c): return chave(c.pos) == chave(r.cell))[0]).theme == tema())


## ID do adversário comum no tema da região: "actor.lacaio", "actor.c_lacaio"…
static func inimigo(papel: String) -> String:
	return "actor." + regras().enemy_prefix[tema()] + papel


static func _ficha(id: String, nome: String, modelo: String, armas: Array, magias: Array, hp: int, protecao: int, gear := []) -> Dictionary:
	return {"gear": gear, "id": "actor." + id, "name": nome, "hp": hp, "speed_mps": 5.0, "weapons": armas, "spells": magias, "armor": protecao, "armor_max": 100, "sheet": "livre", "model": modelo}


static func _por_magia(cat: Dictionary, id: String, nome: String, rec: Dictionary) -> String:
	var m := {"id": "spell." + id, "name": nome, "text": "", "recipe": rec.duplicate(), "balance": "equilibrado", "effects": [], "vfx": []}
	m.merge(Magia.compor(rec, cat.magic))
	cat.spells.append(m)
	return m.id


static func _por_rival(cat: Dictionary, r: Dictionary) -> String:
	var n := nivel_rival(r)
	var ms := []
	for i in r.recipes.size():
		var rec: Dictionary = r.recipes[i].duplicate()
		rec.power = minf(rec.power + 0.1 * (n - int(r.level)), 0.9)
		ms.append(_por_magia(cat, "rival_%s_%d" % [r.id, i], nome_da(rec), rec))
	var x := Ferraria.de_rival(r, n, _item(r.weapon), tema())
	var arma_dele: String = r.weapon
	if x.has("arma"):
		x.arma.uid = "r" + x.arma.uid
		cat.weapons.append(Forja.arma(x.arma, cat))
		arma_dele = cat.weapons[-1].id
	var f := _ficha("rival_" + r.id, r.name, r.model, [arma_dele], ms, 90 + 8 * n, 10 * n, x.gear)
	cat.actors.append(f)
	return f.id


static func utils() -> Array:
	return d.itens.keys().filter(func(x): return int(d.itens[x]) > 0).map(func(x): return [x, int(d.itens[x])]).slice(0, 2)


static func magias_equipadas() -> Array:
	return d.equipadas.filter(func(i): return int(i) < d.magias.size()).map(func(i): return "spell.jornada_%d" % int(i))


## Põe no catálogo da partida o jogador com tudo o que ele tem.
static func _por_jogador(cat: Dictionary) -> void:
	for i in d.magias.size():
		_por_magia(cat, "jornada_%d" % i, d.magias[i].nome, d.magias[i].recipe)
	for it in Ferraria.armas():
		cat.weapons.append(Forja.arma(it, cat))
	cat.actors.append(_ficha("jornada", d.nome, d.modelo, armas_daqui(), magias_equipadas(), 100, mini(int(d.armadura) * int(regras().prices.armor_step), 100), Ferraria.traje(tema())))


static func _dificuldade(nivel: int) -> String:
	return ["difficulty.facil", "difficulty.normal", "difficulty.normal", "difficulty.dificil"][clampi(nivel, 0, 3)]


## Saqueadores desta região, conforme a fama: [[ator, quantos]]
static func bando() -> Array:
	var bs: Array = regras().bands
	return bs[clampi(nivel_aqui(), 0, bs.size() - 1)]


static func abrir_luta(tipo: String) -> void:
	d.luta = {"tipo": tipo, "alvo": "", "nivel": nivel_aqui(), "cel": d.pos.duplicate()}


## Validar os mapas grandes que não serão usados levaria segundos.
static func _so_este_mapa(cat: Dictionary, m: Dictionary) -> void:
	cat.maps = [m]
	cat.match_modes = cat.match_modes.filter(func(x): return x.id == "mode.duelo").map(func(x): return x.merged({"map": m.id}, true))


## Partida de exploração da região onde o jogador está.
static func preparar_regiao() -> Dictionary:
	var base: Catalogo = Catalogo.carregar()
	var cat: Dictionary = base.dados.duplicate(true)
	var b := bioma(aqui())
	_por_jogador(cat)
	_so_este_mapa(cat, regiao(d.pos).map)
	var cfg: Dictionary = (Engine.get_main_loop() as SceneTree).root.get_node("Sessao").de_modo(base.item("mode.duelo"))
	cfg.merge({"modo": "regiao", "mundo": true, "nome_modo": "Região", "mapa": cat.maps[-1].id, "participantes": 2 if d.aliado else 1, "rodadas": 0, "inicio": "predefinido", "tema": b.theme, "dificuldade": _dificuldade(nivel_aqui()),
		"modelo": d.modelo, "personagem": "actor.jornada", "elenco": [_por_aliado(cat, b)] if d.aliado else [], "regime": "livre", "magias": true, "magias_do_jogador": magias_equipadas(), "assumir": false, "vida": int(d.vida), "utils": utils()}, true)
	var c := Catalogo.de_dicionario(cat)
	if not c.valido():
		return {"erro": c.erros[0]}
	d.na_regiao = true
	d.luta = {}
	salvar()
	return {"catalogo": c, "config": cfg}


## Monta a partida: {catalogo, config}, ou {erro}. tipo: duel, pairs, together, bandits, boss, tournament.
static func preparar_luta(tipo: String, alvo := "") -> Dictionary:
	var no := (Engine.get_main_loop() as SceneTree).root
	var base: Catalogo = Catalogo.carregar()
	var sessao := no.get_node("Sessao")
	var cat: Dictionary = base.dados.duplicate(true)
	var r := rival(alvo)
	if tipo == "tournament":
		if d.torneio.is_empty():
			return {"erro": "Inscreva-se primeiro."}
		r = rival(d.torneio.rivais[int(d.torneio.fase)])
	if tipo == "pairs" and not d.aliado:
		return {"erro": "Contrate um aliado na taverna."}
	var nivel: int = nivel_rival(r) if not r.is_empty() else nivel_aqui()
	_por_jogador(cat)
	var elenco := []
	var b := bioma(aqui())
	_so_este_mapa(cat, _regiao_de("luta_" + b.id).map)
	if tipo in ["duel", "tournament", "pairs", "together"]:
		elenco.append(_por_rival(cat, r))
	var cfg: Dictionary
	if tipo in ["duel", "tournament"]:
		cfg = sessao.de_modo(base.item("mode.duelo"))
	elif tipo == "pairs":
		cfg = sessao.de_modo(base.item("mode.duelo"))
		var outro: Dictionary = _do_tema(regras().rivals).filter(func(x): return x.id != r.id)[_sorte("dupla" + r.id).randi() % (_do_tema(regras().rivals).size() - 1)]
		cfg.merge({"modo": "livre", "participantes": 4, "equipes": 2, "inicio": "equipes", "nome_modo": "Duplas", "armas": [regras().start.weapons[tema()][1]]}, true)
		elenco += [_por_aliado(cat, b), _por_rival(cat, outro)]
	else:
		cfg = sessao.de_modo(base.item("mode.sobrevivencia"))
		cfg.participantes = 1
		cfg.ondas.list = []
		if tipo == "together":
			cfg.participantes = 2
		elif d.aliado:
			cfg.participantes = 2
			elenco.append(_por_aliado(cat, b))
		var bando := func(l: Array) -> Array: return l.map(func(x): return {"actor": inimigo(x[0]), "count": int(x[1])})
		if tipo == "boss":
			var ch: Dictionary = base.item(inimigo("guardiao")).duplicate(true)
			var x: Dictionary = regras().boss
			ch.merge({"id": "actor.chefe_regiao", "name": x.names[b.id], "hp": int(x.hp + x.per_level * nivel), "spells": ["spell.pisao",
				_por_magia(cat, "chefe_0", "", {"element": b.element, "form": "form.cone", "touch": "", "power": 0.5}), _por_magia(cat, "chefe_1", "", {"element": b.element, "form": "form.chuva", "touch": "", "power": 0.4})]}, true)
			cat.spells[-1].name = "Fúria do Guardião"
			cat.spells[-2].name = "Sopro do Guardião"
			cat.actors.append(ch)
			cfg.ondas.list = [bando.call(x.guards), [{"actor": ch.id, "count": 1}]]
		else:
			var bs: Array = regras().bands
			var n := clampi(nivel, 0, bs.size() - 2)
			cfg.ondas.list = [bando.call(bs[n]), bando.call(bs[n + 1])]
		cfg.nome_modo = {"boss": "Chefe", "together": "Lado a lado"}.get(tipo, "Saqueadores")
	cfg.merge({"mundo": true, "mapa": cat.maps[-1].id, "clima": {"base": b.weather}, "tema": b.theme, "dificuldade": _dificuldade(nivel),
		"modelo": d.modelo, "personagem": "actor.jornada", "elenco": elenco, "regime": "livre", "magias": true, "magias_do_jogador": magias_equipadas(), "assumir": false, "vida": int(d.vida) if tipo != "tournament" else 100,
		"utils": utils()}, true)
	cfg.torneio = tipo == "tournament"
	var c := Catalogo.de_dicionario(cat)
	if not c.valido():
		return {"erro": c.erros[0]}
	d.luta = {"tipo": tipo, "alvo": r.get("id", ""), "nivel": nivel, "cel": d.pos.duplicate()}
	salvar()
	return {"catalogo": c, "config": cfg}


static func _por_aliado(cat: Dictionary, b: Dictionary) -> String:
	var ms := []
	for f in ["form.projetil", "form.escudo"]:
		var rec := {"element": b.element, "form": f, "touch": "", "power": 0.35}
		ms.append(_por_magia(cat, "aliado_" + f.trim_prefix("form."), nome_da(rec), rec))
	cat.actors.append(_ficha("aliado", "Aliado", _item(tema()).characters[0 if d.modelo != _item(tema()).characters[0] else 1], [regras().start.weapons[tema()][1]], ms, 100, 20))
	return "actor.aliado"


## Resultado da luta, uma única vez. `vida` e `itens`: como o jogador terminou. Devolve as linhas para a tela.
static func concluir(venceu: bool, vida := 0, itens := {}) -> PackedStringArray:
	var t := PackedStringArray()
	var l: Dictionary = d.get("luta", {})
	if l.is_empty():
		return t
	d.luta = {}
	for k in itens:
		d.itens[k] = int(itens[k])
	var rv := rival(l.alvo)
	if l.tipo in ["bandits", "boss", "pairs"]:
		d.aliado = false
	if l.tipo in ["duel", "pairs", "tournament"]:
		var h: Dictionary = d.rivais.get_or_add(l.alvo, {"vitorias": 0, "derrotas": 0, "ultima": ""})
		h["derrotas" if venceu else "vitorias"] += 1
		h.ultima = "perdeu" if venceu else "venceu"
	if not venceu:
		var x: Dictionary = regras().loss
		var perde: int = mini(roundi(d.moedas * x.coins_pct / 100.0), int(x.coins_max))
		d.moedas -= perde
		d.vida = int(x.health)
		d.evento = {}
		d.onde = []
		d.entrada = []
		if l.tipo == "tournament":
			d.torneio = {}
			t.append("Você saiu do torneio.")
		t.append("−%d moedas. Descanse antes da próxima luta." % perde)
		salvar()
		return t
	if l.tipo != "tournament":
		d.vida = clampi(vida, int(regras().min_health), 100)
	if l.tipo == "bandits":
		if d.evento.is_empty():
			d.get_or_add("limpos", {})[chave(l.cel)] = int(d.dia)
		d.evento = {}
		for m in d.missoes:
			if m.tipo == "bandos":
				m.feito = mini(int(m.feito) + 1, int(m.total))
	if l.tipo in ["duel", "pairs"]:
		for m in d.missoes:
			if m.tipo == "rival" and m.alvo == l.alvo:
				m.feito = m.total
	if l.tipo == "tournament":
		d.torneio.fase += 1
		if int(d.torneio.fase) < d.torneio.rivais.size():
			t.append("Você passou de fase. Falta%s %d." % ["m" if d.torneio.rivais.size() - int(d.torneio.fase) > 1 else "", d.torneio.rivais.size() - int(d.torneio.fase)])
			salvar()
			return t
		d.torneio = {}
		t.append("Campeão do torneio!")
	var antes := nivel_fama()
	var p := premio(l.tipo, int(l.nivel))
	d.moedas += p.moedas
	d.fama += p.fama
	t.append("+%d moedas   ·   +%d de fama" % [p.moedas, p.fama])
	t.append_array(Ferraria.cair(l.tipo, int(l.nivel), tema(celula(l.cel))))
	if l.tipo == "boss" and not d.chefes.has(chave(l.cel)):
		d.chefes.append(chave(l.cel))
		var el: String = bioma(celula(l.cel)).element
		var pecas := [["elements", el]] if not tem_peca("elements", el) else []
		while pecas.size() < 2:
			var q := _peca_que_falta(_sorte("chefe%d" % pecas.size()), "")
			if q.is_empty() or pecas.has(q):
				break
			pecas.append(q)
		for q in pecas:
			d.pecas[q[0]].append(q[1])
			t.append("Aprendeu: %s (%s)" % [nome_peca(q[0], q[1]), GRUPOS[q[0]].to_lower()])
	if nivel_fama() > antes:
		t.append("Agora você é %s: regiões novas se abriram." % posto())
	if not rv.is_empty() and l.tipo != "together" and nivel_rival(rv) > int(l.nivel):
		t.append("%s vai treinar para a revanche." % rv.name)
	salvar()
	return t


# --- Salão de partidas: os modos do jogo, com as regras de cada um e o tema da região ---

const MAPAS_SALAO := {"theme.medieval": "map.vale", "theme.contemporaneo": "map.vale", "theme.futurista": "map.estacao"}


static func preparar_salao(modo: String) -> Dictionary:
	var cat: Dictionary = Catalogo.carregar().dados.duplicate(true)
	_por_jogador(cat)
	# No salão todos usam o equipamento do modo: nada forjado entra.
	var eu: Dictionary = cat.actors[-1]
	eu.gear = []
	eu.weapons = eu.weapons.filter(func(w): return not w.begins_with("weapon.forja_"))
	if eu.weapons.is_empty():
		eu.weapons = [regras().start.weapons[tema()][0]]
	var reg: Dictionary = cat.match_modes.filter(func(x): return x.id == modo)[0]
	if reg.map == "map.vale":
		reg.map = MAPAS_SALAO[tema()]
	cat.maps = cat.maps.filter(func(m): return m.id == reg.map)
	cat.match_modes = [reg]
	var c := Catalogo.de_dicionario(cat)
	if not c.valido():
		return {"erro": c.erros[0]}
	var no := (Engine.get_main_loop() as SceneTree).root
	no.get_node("Dados").catalogo = c
	var cfg: Dictionary = no.get_node("Sessao").de_modo(reg)
	cfg.merge({"salao": true, "tema": tema(), "dificuldade": _dificuldade(nivel_fama()), "modelo": d.modelo, "magias_do_jogador": magias_equipadas(), "assumir": true}, true)
	if reg.has("waves"):
		cfg.ondas = reg.waves.duplicate(true)
		cfg.ondas.list = cfg.ondas.list.map(func(o): return o.map(func(x): return {"actor": inimigo(x.actor.trim_prefix("actor.")), "count": x.count}))
	return {"catalogo": c, "config": cfg}


## Prêmio do salão. O equipamento é o do modo, então perder não custa nada.
static func concluir_salao(venceu: bool, posicao: int, eliminacoes: int) -> PackedStringArray:
	var s: Dictionary = regras().salon
	var m := int(s.per_kill) * eliminacoes + (int(s.win) if venceu else int(s.place[posicao - 1]) if posicao >= 1 and posicao <= s.place.size() else 0)
	if m == 0 or d.is_empty():
		return PackedStringArray()
	d.moedas += m
	salvar()
	return PackedStringArray(["+%d moedas do salão" % m])
