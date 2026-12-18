class_name Magia
extends RefCounted
## Receita de magia: elemento + forma + toque + força. A receita é a fonte; os números saem dela pelo bloco `magic` do catálogo.


## Regras da partida em curso. Pelo nó, e não pelo nome: o Catalogo usa esta classe antes de o autoload existir.
static func _vigentes() -> Dictionary:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Dados").catalogo.dados.magic


static func achar(regras: Dictionary, grupo: String, id: String) -> Dictionary:
	for x in regras.get(grupo, []):
		if x.id == id:
			return x
	return {}


static func elemento(m: Dictionary, regras: Dictionary = {}) -> Dictionary:
	if not m.has("recipe"):
		return {}
	return elemento_de(m.recipe, regras if not regras.is_empty() else _vigentes())


static var _mistos := {}


## O elemento da receita. Com dois, devolve a mistura: cada um entra com parte da força, e alguns pares viram outra coisa.
static func elemento_de(rec: Dictionary, regras: Dictionary) -> Dictionary:
	var a := achar(regras, "elements", rec.element)
	var id2: String = rec.get("element2", "")
	var bl: Dictionary = regras.get("blend", {})
	if id2 == "" or id2 == rec.element or a.is_empty() or bl.is_empty():
		return a
	var b := achar(regras, "elements", id2)
	if b.is_empty():
		return a
	var chave: String = rec.element + "|" + id2
	if _mistos.has(chave) and _mistos[chave][0] == bl.hash():
		return _mistos[chave][1]
	var par := {}
	for x in bl.pairs:
		if x.elements.has(rec.element) and x.elements.has(id2):
			par = x
	var p := {}
	for k in b.params:
		if not bl.own.has(k):
			p[k] = b.params[k]
	for k in a.params:
		p[k] = a.params[k]
	for k in p:
		if bl.scaled.has(k):
			p[k] = snappedf(p[k] * bl.share, 0.01)
	for k in par.get("params", {}):
		p[k] = par.params[k]
	var nomes := {}
	for op in a.names:
		nomes[op] = "%s de %s" % [bl.nouns[op], par.name] if not par.is_empty() else a.names[op] + " e " + b.name
	var r := {"id": a.id, "second": id2, "blend": par.get("id", ""), "name": par.get("name", a.name + " e " + b.name),
		"text": par.text if not par.is_empty() else "%s %s Cada um com %.0f%% da força." % [a.text, b.text, bl.share * 100.0],
		"color": par.color if not par.is_empty() else "#" + Color(a.color).lerp(Color(b.color), 0.4).to_html(false),
		"damage_factor": (a.damage_factor + b.damage_factor) / 2.0, "params": p, "names": nomes, "boon": a.boon}
	_mistos[chave] = [bl.hash(), r]
	return r


## Números do toque, ou vazio se a magia não tiver esse toque.
static func toque(m: Dictionary, nome: String) -> Dictionary:
	if not m.has("recipe") or m.recipe.touch != "touch." + nome:
		return {}
	return achar(_vigentes(), "touches", m.recipe.touch).get("params", {})


static func problemas(m: Dictionary, regras: Dictionary) -> PackedStringArray:
	var e := PackedStringArray()
	var r: Dictionary = m.recipe
	var f := achar(regras, "forms", r.form)
	if r.get("element2", "") != "" and (achar(regras, "elements", r.element2).is_empty() or r.element2 == r.element):
		e.append("%s: segundo elemento inválido" % m.id)
	elif f.is_empty() or achar(regras, "elements", r.element).is_empty():
		e.append("%s: receita com elemento ou forma que não existe" % m.id)
	elif r.touch != "" and (not f.touches.has(r.touch) or achar(regras, "touches", r.touch).is_empty()):
		e.append("%s: o toque %s não combina com %s" % [m.id, r.touch, f.name])
	elif f.operation != m.operation:
		e.append("%s: operação diferente da forma" % m.id)
	return e


## Campos calculados: operação, custo, recarga, preparação, cor e o bloco da operação.
static func compor(receita: Dictionary, regras: Dictionary) -> Dictionary:
	var f := achar(regras, "forms", receita.form)
	var el := elemento_de(receita, regras)
	var t := achar(regras, "touches", receita.touch)
	var p: float = clampf(receita.power, 0.0, 1.0)
	var b := {}
	for k in f.base:
		b[k] = snappedf(lerpf(f.base[k][0], f.base[k][1], p), 0.01)
	for k in ["damage", "retort"]:
		if b.has(k):
			b[k] = roundf(b[k] * el.damage_factor * (t.params.factor if receita.touch == "touch.perseguir" else 1.0))
	for k in ["count", "amount"]:
		if b.has(k):
			b[k] = roundf(b[k])
	if b.has("hp"):
		b.hp = roundf(b.hp * el.params.get("wall_factor", 1.0))
	if receita.touch == "touch.durar" and b.has("duration_s"):
		b.duration_s = snappedf(b.duration_s * t.params.factor, 0.1)
	for k in ["damage", "hp"]:
		if b.has(k):
			b[k] = maxf(b[k], 1.0)
	var r := {"operation": f.operation, "color": el.color,
		"cost": roundf(lerpf(f.cost[0], f.cost[1], p) * t.get("cost_factor", 1.0) * (regras.blend.cost_factor if el.has("second") else 1.0)),
		"cooldown_s": snappedf(lerpf(f.cooldown_s[0], f.cooldown_s[1], p) * t.get("params", {}).get("cooldown_factor", 1.0), 0.1), "cast_s": snappedf(lerpf(f.cast_s[0], f.cast_s[1], p), 0.01)}
	r[f.operation] = b
	return r


## Cópia da magia com o dano e o tamanho de quem segurou o botão (carga de 0 a 1).
static func carregada(m: Dictionary, carga: float) -> Dictionary:
	var t := toque(m, "carregar")
	if t.is_empty() or carga <= 0.0:
		return m
	var r := m.duplicate(true)
	var b: Dictionary = r[r.operation]
	b.damage = roundf(b.damage * (1.0 + t.bonus * carga))
	for k in ["splash_m", "radius_m", "dist_m"]:
		if b.has(k):
			b[k] *= 1.0 + 0.35 * carga
	return r


static func bonus_em_texto(b: Dictionary, f: float) -> String:
	var l := PackedStringArray()
	for k in [["damage_pct", "+%.0f%% de dano"], ["resist_pct", "recebe %.0f%% menos dano"], ["recharge_pct", "magias recarregam %.0f%% mais rápido"], ["regen_hps", "recupera %.1f de vida por segundo"],
			["speed_pct", "+%.0f%% de velocidade"], ["steady_pct", "é empurrado %.0f%% menos"], ["armor_hps", "recupera %.1f de proteção por segundo"], ["steal_pct", "rouba %.0f%% do dano como vida"]]:
		if b.has(k[0]):
			l.append(k[1] % (b[k[0]] * f))
	if b.has("shield"):
		l.append("ganha um escudo de %.0f a cada %.0f s" % [b.shield * f, b.shield_every_s])
	return "Bônus: " + ", ".join(l) + "."


## Frase curta que explica a magia a quem monta.
static func explicar(m: Dictionary, regras: Dictionary) -> String:
	var r: Dictionary = m.recipe
	var s: String = achar(regras, "forms", r.form).text
	if m.operation in ["totem", "passive"]:
		s += " " + bonus_em_texto(elemento_de(r, regras).boon, m[m.operation].strength)
	else:
		s += " " + elemento_de(r, regras).text
	var pr: Dictionary = elemento_de(r, regras).params
	if m.operation == "wall":
		s += " Barra gente e tiros, e quebra se apanhar." if pr.get("solid", 0) > 0 else " Dá para atravessar, mas dói."
	if r.touch != "":
		s += " " + achar(regras, "touches", r.touch).text
	return s
