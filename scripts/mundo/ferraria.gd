class_name Ferraria
extends RefCounted
## Peças forjadas do jogador na jornada: achar, comprar, criar, editar, desmontar, vestir e vender.
## As ações devolvem "" ou o motivo da recusa. Guarda tudo em Jornada.d: forjados, vestidos, componentes e habilidades.


static func _eco() -> Dictionary:
	return Forja.dados().economy


## Jornadas de antes da forja ganham os campos ao abrir.
static func completar() -> void:
	var d := Jornada.d
	for x in [["forjados", []], ["vestidos", {}], ["componentes", {}], ["habilidades", []], ["levados", []], ["modulos", []]]:
		if not d.has(x[0]):
			d[x[0]] = x[1].duplicate()
	if not d.get("temas_forja", []).has(Jornada.tema()):
		_ensinar_basico(Jornada.tema())


## Na primeira vez em cada tema o jogador já conhece o bastante para forjar qualquer família de lá.
static func _ensinar_basico(tema: String) -> void:
	Jornada.d.get_or_add("temas_forja", []).append(tema)
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%s" % [int(Jornada.d.semente), tema])
	var ms: Array = Forja.dados().brands.filter(func(m): return m.theme == Forja.curto(tema))
	var casa: String = ms[r.randi() % ms.size()].id
	for f in Forja.familias(tema):
		for s in f.slots:
			var l := Forja.componentes(s, tema).filter(func(c): return c.ends_with("@" + casa))
			aprender(s, l[r.randi() % l.size()])


static func conhece(encaixe: String, comp: String) -> bool:
	return Jornada.d.componentes.get(encaixe, []).has(comp)


static func conhecidos(encaixe: String, tema: String) -> Array:
	return Forja.componentes(encaixe, tema).filter(func(c): return conhece(encaixe, c))


static func tem_modulo(id: String) -> bool:
	return Jornada.d.get("modulos", []).has(id)


static func sabe(habilidade: String) -> bool:
	return habilidade == "" or Jornada.d.habilidades.has(habilidade)


static func aprender(encaixe: String, comp: String) -> bool:
	if conhece(encaixe, comp):
		return false
	Jornada.d.componentes.get_or_add(encaixe, []).append(comp)
	return true


## [conhecidos, existentes] no tema, para mostrar o quanto falta descobrir.
static func descobertas(tema: String) -> Array:
	var tem := 0
	var ha := 0
	for s in Forja.dados().slots:
		var l := Forja.componentes(s, tema)
		ha += l.size()
		tem += l.filter(func(c): return conhece(s, c)).size()
	return [tem, ha]


static func item(uid: String) -> Dictionary:
	for i in Jornada.d.get("forjados", []):
		if i.uid == uid:
			return i
	return {}


static func da_arma(ref: String) -> Dictionary:
	return item(ref.trim_prefix("weapon.forja_")) if ref.begins_with("weapon.forja_") else {}


static func ref(it: Dictionary) -> String:
	return "weapon.forja_" + it.uid


static func serve(it: Dictionary, tema: String) -> bool:
	return it.theme == Forja.curto(tema)


static func armas() -> Array:
	return Jornada.d.get("forjados", []).filter(func(i): return Forja.e_arma(i))


## O que está vestido e vale neste tema.
static func traje(tema: String) -> Array:
	return Jornada.d.get("vestidos", {}).values().map(func(u): return item(u)).filter(func(i): return not i.is_empty() and serve(i, tema))


## Encaixe do corpo: cada tema tem o seu conjunto.
static func vestido(it: Dictionary) -> bool:
	return Jornada.d.vestidos.get(it.theme + "/" + it.family, "") == it.uid


static func alternar_vestido(it: Dictionary) -> void:
	var k: String = it.theme + "/" + it.family
	if vestido(it):
		Jornada.d.vestidos.erase(k)
	else:
		Jornada.d.vestidos[k] = it.uid
	Jornada.salvar()


static func _guardar(it: Dictionary) -> void:
	Jornada.d.forjados.append(it)
	if Forja.e_arma(it):
		Jornada.d.armas.append(ref(it))
	elif not Jornada.d.vestidos.has(it.theme + "/" + it.family):
		Jornada.d.vestidos[it.theme + "/" + it.family] = it.uid
	registrar(it)


## Põe a arma no catálogo em uso, para o corpo na região poder empunhá-la na hora.
static func registrar(it: Dictionary) -> void:
	if Forja.e_arma(it):
		(Engine.get_main_loop() as SceneTree).root.get_node("Dados").catalogo.por_peca(it)


static func _soltar(it: Dictionary) -> void:
	var d := Jornada.d
	d.forjados = d.forjados.filter(func(i): return i.uid != it.uid)
	for k in d.vestidos.keys():
		if d.vestidos[k] == it.uid:
			d.vestidos.erase(k)
	d.armas.erase(ref(it))
	d.empunhadas.erase(ref(it))
	if d.empunhadas.is_empty() and not d.armas.is_empty():
		d.empunhadas = [d.armas[0]]


static func cheio() -> bool:
	return Jornada.d.forjados.size() >= int(_eco().max_items)


static func pode_soltar(it: Dictionary) -> String:
	return "É a sua única arma." if Forja.e_arma(it) and Jornada.d.armas.size() <= 1 else ""


static func preco_venda(it: Dictionary) -> int:
	return roundi(Forja.preco(it) * _eco().sell)


static func vender(it: Dictionary) -> String:
	var e := pode_soltar(it)
	if e != "":
		return e
	_soltar(it)
	Jornada.d.moedas += preco_venda(it)
	Jornada.salvar()
	return ""


## O que o jogador aprenderia desmontando: [[encaixe, componente]] e habilidades.
static func novidades(it: Dictionary) -> Array:
	var l := []
	for s in it.parts:
		if not conhece(s, it.parts[s]):
			l.append(Forja.nome_componente(s, it.parts[s]))
	for h in [["passives", it.passive], ["actives", it.active]]:
		if not sabe(h[1]):
			l.append(Forja.achar(h[0], h[1]).name)
	for m in it.get("mods", []):
		if not tem_modulo(m):
			l.append(Forja.achar("modules", m).name)
	return l


static func desmontar(it: Dictionary) -> String:
	var e := pode_soltar(it)
	if e != "":
		return e
	for s in it.parts:
		aprender(s, it.parts[s])
	for h in [it.passive, it.active]:
		if not sabe(h):
			Jornada.d.habilidades.append(h)
	for m in it.get("mods", []):
		if not tem_modulo(m):
			Jornada.d.modulos.append(m)
	_soltar(it)
	Jornada.d.moedas += roundi(Forja.preco(it) * _eco().scrap)
	Jornada.salvar()
	return ""


# --- Criar e editar ---

## Por que esta peça não pode sair da bancada, sem olhar as moedas.
static func impede(it: Dictionary) -> String:
	var e := Forja.problema(it)
	if e != "":
		return e.capitalize() + "."
	var antes := item(it.uid)
	var r := Forja.raridade(it.rarity)
	if Jornada.nivel_fama() < int(r.fame) and antes.get("rarity", "") != it.rarity:
		return "Peça %s pede fama: %s." % [r.name.to_lower(), Jornada.regras().ranks[int(r.fame)][1]]
	for s in it.parts:
		if not conhece(s, it.parts[s]) and antes.get("parts", {}).get(s, "") != it.parts[s]:
			return "Você ainda não conhece: %s." % Forja.nome_componente(s, it.parts[s])
	for h in ["passive", "active"]:
		if not sabe(it[h]) and antes.get(h, "") != it[h]:
			return "Você ainda não conhece essa habilidade."
	for m in it.get("mods", []):
		if not tem_modulo(m) and not antes.get("mods", []).has(m):
			return "Você ainda não tem o projeto: %s." % Forja.achar("modules", m).name
	if antes.is_empty() and cheio():
		return "A mochila está cheia: venda ou desmonte uma peça."
	return ""


## Nova: preço inteiro. Editar: a diferença, se ficar mais cara, e a mão de obra.
static func custo(it: Dictionary) -> int:
	var antes := item(it.uid)
	if antes.is_empty():
		return Forja.preco(it)
	if JSON.stringify([antes.parts, antes.rarity, antes.passive, antes.active, antes.get("mods", [])], "", true) == JSON.stringify([it.parts, it.rarity, it.passive, it.active, it.get("mods", [])], "", true):
		return 0
	return maxi(Forja.preco(it) - Forja.preco(antes), 0) + int(_eco().edit_fee)


static func forjar(it: Dictionary) -> String:
	var e := impede(it)
	if e != "":
		return e
	var c := custo(it)
	if Jornada.d.moedas < c:
		return "Faltam %d moedas." % (c - int(Jornada.d.moedas))
	Jornada.d.moedas -= c
	var novo := it.duplicate(true)
	if novo.get("name", "").strip_edges() == "":
		novo.name = Forja.nome(novo)
	var antes := item(it.uid)
	if antes.is_empty():
		_guardar(novo)
	else:
		Jornada.d.forjados[Jornada.d.forjados.find(antes)] = novo
		registrar(novo)
	Jornada.salvar()
	return ""


# --- Loja do dia ---

static func estoque() -> Array:
	var r := Jornada._sorte("forja" + Jornada.chave(Jornada.d.pos))
	var l := []
	var sorte := 0.25 * Jornada.nivel_fama()
	for k in int(_eco().stock_weapons):
		l.append(Forja.sortear(r, Jornada.tema(), {}, sorte))
	for k in int(_eco().stock_armor):
		l.append(Forja.sortear(r, Jornada.tema(), {"group": "armadura"}, sorte))
	return l.filter(func(i): return not Jornada.d.levados.has(i.uid))


static func comprar(it: Dictionary) -> String:
	if not estoque().any(func(i): return i.uid == it.uid):
		return "Hoje não vendem isso aqui."
	if cheio():
		return "A mochila está cheia: venda ou desmonte uma peça."
	var p := Forja.preco(it)
	if Jornada.d.moedas < p:
		return "Faltam %d moedas." % (p - int(Jornada.d.moedas))
	Jornada.d.moedas -= p
	Jornada.d.levados = (Jornada.d.levados + [it.uid]).slice(-30)
	_guardar(it)
	Jornada.salvar()
	return ""


## Projetos à venda hoje: {tipo, encaixe, id, nome, preco}. Só o que o jogador ainda não conhece.
static func projetos() -> Array:
	var r := Jornada._sorte("projetos" + Jornada.chave(Jornada.d.pos))
	var t := Jornada.tema()
	var todos := []
	for s in Forja.dados().slots:
		if Forja.familias(t).any(func(f): return f.slots.has(s)):
			for c in Forja.componentes(s, t):
				todos.append([s, c])
	var l := []
	for x in Jornada._embaralhar(todos, r).slice(0, int(_eco().stock_pieces) * 2):
		l.append({"tipo": "componente", "encaixe": x[0], "id": x[1], "nome": "%s: %s" % [Forja.dados().slots[x[0]], Forja.nome_componente(x[0], x[1])], "preco": roundi(_eco().blueprint * Forja.marca(x[1]).mods.get("preco", 1.0))})
	for g in ["passives", "actives"]:
		var h: Dictionary = Forja.dados()[g][r.randi() % Forja.dados()[g].size()]
		l.append({"tipo": "habilidade", "encaixe": "", "id": h.id, "nome": "%s: %s" % ["Passiva" if g == "passives" else "Ativa", h.name], "preco": int(_eco().blueprint_ability)})
	var ms: Array = Jornada._embaralhar(Forja.dados().modules.filter(func(m): return not tem_modulo(m.id)), r)
	for m in ms.slice(0, 3):
		l.append({"tipo": "modulo", "encaixe": "", "id": m.id, "nome": m.name, "preco": roundi(_eco().blueprint_module * m.price)})
	return l.filter(func(p): return not conhece(p.encaixe, p.id) if p.tipo == "componente" else p.tipo == "modulo" or not sabe(p.id))


static func comprar_projeto(p: Dictionary) -> String:
	for x in projetos():
		if x.id == p.id and x.encaixe == p.encaixe:
			if Jornada.d.moedas < x.preco:
				return "Faltam %d moedas." % (x.preco - int(Jornada.d.moedas))
			Jornada.d.moedas -= x.preco
			if x.tipo == "modulo":
				Jornada.d.modulos.append(x.id)
			elif x.tipo == "componente":
				aprender(x.encaixe, x.id)
			else:
				Jornada.d.habilidades.append(x.id)
			Jornada.salvar()
			return ""
	return "Hoje não vendem isso aqui."


# --- Achados nas lutas ---

## Peça que cai depois de uma vitória. Devolve as linhas para a tela.
static func cair(tipo: String, nivel: int, tema: String) -> PackedStringArray:
	var t := PackedStringArray()
	completar()
	var d := Jornada.d
	d.quedas = int(d.get("quedas", 0)) + 1
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|queda|%d" % [int(d.semente), int(d.quedas)])
	if r.randf() > _eco().drop.get(tipo, 0.0):
		return t
	var pede := {"group": "armadura"} if r.randf() < 0.4 else {}
	if tipo == "boss":
		pede.rarity = "lendaria" if r.randf() < 0.3 else "epica"
	var it := Forja.sortear(r, tema, pede, _eco().drop_luck.get(tipo, 0.0) + 0.15 * nivel)
	if cheio():
		d.moedas += preco_venda(it)
		t.append("Achou %s, mas a mochila está cheia: +%d moedas" % [it.name, preco_venda(it)])
		return t
	_guardar(it)
	t.append("Achou: %s (%s)" % [it.name, Forja.raridade(it.rarity).name.to_lower()])
	return t


## Arma e traje de um rival: sempre os mesmos para o mesmo nível.
static func de_rival(r: Dictionary, nivel: int, base: Dictionary, tema: String) -> Dictionary:
	if nivel < 2:
		return {"gear": []}
	var g := RandomNumberGenerator.new()
	g.seed = hash(r.id + str(nivel))
	var rar: String = ["rara", "epica", "lendaria"][clampi(nivel - 2, 0, 2)]
	var fam := ""
	for f in Forja.familias(tema, ["corpo", "distancia"]):
		if f.base == base.id or fam == "" and (f.group == "distancia") == (base.kind == "projectile"):
			fam = f.id
	var x := {"gear": []}
	x.arma = Forja.sortear(g, tema, {"family": fam, "rarity": rar})
	if nivel >= 3:
		for f in ["elmo", "peitoral"]:
			x.gear.append(Forja.sortear(g, tema, {"family": f, "rarity": "incomum"}))
	return x
