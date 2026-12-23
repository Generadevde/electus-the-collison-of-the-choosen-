class_name Forja
extends RefCounted
## Armas, armaduras e relíquias feitas de componentes de marcas. Só regras: sorteia, calcula e dá nome e preço.
## Peça: {uid, family, theme, rarity, parts: {encaixe: "forma@marca"}, passive, active, name}. Os números saem sempre das partes.

const ARQUIVO := "res://data/forja.json"
static var _d := {}
static var _indice := {}


static func dados() -> Dictionary:
	if _d.is_empty():
		_d = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	return _d


static func achar(grupo: String, id: String) -> Dictionary:
	var k := grupo + "/" + id
	if not _indice.has(k):
		_indice[k] = {}
		for x in dados()[grupo]:
			if x.id == id:
				_indice[k] = x
	return _indice[k]


## Efeito de uma passiva, ou {}.
static func passiva(id: String) -> Dictionary:
	return {} if id == "" else achar("passives", id).get("effect", {})


## Módulos instalados na peça, como registros.
static func modulos(it: Dictionary) -> Array:
	return it.get("mods", []).map(func(m): return achar("modules", m)).filter(func(m): return not m.is_empty())


## Quantos módulos cabem: só em armas, conforme a raridade.
static func encaixes(it: Dictionary) -> int:
	return int(raridade(it.rarity).get("sockets", 0)) if e_arma(it) else 0


static func modulos_para(fam: Dictionary) -> Array:
	return dados().modules.filter(func(m): return m.group == fam.group or m.group == "armas" and fam.group in ["corpo", "distancia"])


static func familia(id: String) -> Dictionary:
	return achar("families", id)


static func raridade(id: String) -> Dictionary:
	return achar("rarities", id)


static func ordem(id: String) -> int:
	for i in dados().rarities.size():
		if dados().rarities[i].id == id:
			return i
	return 0


## Forma de um componente "forma@marca".
static func forma(encaixe: String, comp: String) -> Dictionary:
	var id := comp.get_slice("@", 0)
	for p in dados().pieces[encaixe]:
		if p.id == id:
			return p
	return {}


static func marca(comp: String) -> Dictionary:
	return achar("brands", comp.get_slice("@", 1))


static func nome_componente(encaixe: String, comp: String) -> String:
	return "%s %s" % [forma(encaixe, comp).name, marca(comp).name]


static func curto(tema: String) -> String:
	return tema.trim_prefix("theme.")


static func familias(tema: String, grupos := []) -> Array:
	return dados().families.filter(func(f): return f.themes.has(curto(tema)) and (grupos.is_empty() or grupos.has(f.group)))


## Todos os componentes de um encaixe neste tema.
static func componentes(encaixe: String, tema: String) -> Array:
	var t := curto(tema)
	var l := []
	for p in dados().pieces[encaixe]:
		if p.themes.has(t):
			for m in dados().brands:
				if m.theme == t:
					l.append(p.id + "@" + m.id)
	return l


static func e_arma(item: Dictionary) -> bool:
	return familia(item.family).group != "armadura"


static func habilidades(grupo: String, fam: Dictionary) -> Array:
	var g: String = fam.group
	return dados()[grupo].filter(func(x): return x.group == g or x.group == "armas" and g != "armadura")


# --- Sorteio ---

static func sortear_raridade(r: RandomNumberGenerator, sorte := 0.0) -> String:
	var total := 0.0
	var pesos := []
	for i in dados().rarities.size():
		pesos.append(dados().rarities[i].weight * pow(1.0 + sorte, i))
		total += pesos[-1]
	var x := r.randf() * total
	for i in pesos.size():
		x -= pesos[i]
		if x <= 0.0:
			return dados().rarities[i].id
	return dados().rarities[0].id


## Peça nova. `pede`: {family, rarity, group, brand} para fixar alguma parte do sorteio.
static func sortear(r: RandomNumberGenerator, tema: String, pede := {}, sorte := 0.0) -> Dictionary:
	var fs := familias(tema, [pede.group] if pede.has("group") else ["corpo", "distancia"])
	var f: Dictionary = familia(pede.family) if pede.has("family") else fs[r.randi() % fs.size()]
	var rar: String = pede.get("rarity", "")
	if rar == "":
		rar = sortear_raridade(r, sorte)
	var partes := {}
	# As peças boas tendem a ser quase todas da mesma marca.
	var casa: String = pede.get("brand", "")
	if casa == "":
		var ms: Array = dados().brands.filter(func(m): return m.theme == curto(tema))
		casa = ms[r.randi() % ms.size()].id
	for s in f.slots:
		var l := componentes(s, tema)
		if r.randf() < 0.25 + 0.1 * ordem(rar):
			l = l.filter(func(c): return c.ends_with("@" + casa))
		partes[s] = l[r.randi() % l.size()]
	var it := {"uid": "%08x" % r.randi(), "family": f.id, "theme": curto(tema), "rarity": rar, "parts": partes, "passive": "", "active": ""}
	if raridade(rar).passive > 0:
		var ps := habilidades("passives", f)
		it.passive = ps[r.randi() % ps.size()].id
	if raridade(rar).active > 0:
		var ats := habilidades("actives", f)
		it.active = ats[r.randi() % ats.size()].id
	# Algumas já vêm com módulo: é assim que o jogador conhece os que ainda não tem.
	it.mods = []
	var ms := modulos_para(f)
	for k in int(raridade(rar).get("sockets", 0)) if f.group in ["corpo", "distancia"] else 0:
		if r.randf() < dados().economy.module_chance * (1 + ordem(rar)):
			var m: Dictionary = ms[r.randi() % ms.size()]
			if not it.mods.has(m.id) and not (m.has("element") and it.mods.any(func(x): return achar("modules", x).has("element"))):
				it.mods.append(m.id)
	it.name = nome(it)
	return it


static func nome(it: Dictionary) -> String:
	var f := familia(it.family)
	var comp: String = it.parts[f.main]
	var n := "%s %s" % [forma(f.main, comp).name, marca(comp).name]
	if it.active != "":
		return "%s, %s" % [n, achar("actives", it.active).name]
	if it.passive != "":
		return n + " " + achar("passives", it.passive).name
	return n


static func problema(it: Dictionary) -> String:
	var f := familia(it.get("family", ""))
	if f.is_empty() or not f.themes.has(it.get("theme", "")) or raridade(it.get("rarity", "")).is_empty():
		return "peça desconhecida"
	for s in f.slots:
		if not componentes(s, it.theme).has(it.parts.get(s, "")):
			return "componente inválido em %s" % dados().slots[s]
	if (it.passive != "") != (raridade(it.rarity).passive > 0) or it.passive != "" and not habilidades("passives", f).any(func(x): return x.id == it.passive):
		return "passiva inválida"
	if (it.active != "") != (raridade(it.rarity).active > 0) or it.active != "" and not habilidades("actives", f).any(func(x): return x.id == it.active):
		return "habilidade ativa inválida"
	var ms: Array = it.get("mods", [])
	if ms.size() > encaixes(it):
		return "módulos demais para esta raridade"
	for k in ms.size():
		if not modulos_para(f).any(func(x): return x.id == ms[k]) or ms.find(ms[k]) != k:
			return "módulo inválido"
	if ms.filter(func(x): return achar("modules", x).has("element")).size() > 1:
		return "só cabe um módulo de elemento"
	return ""


# --- Números ---

const SOMAM := ["passo", "energia", "regen", "resist", "magia", "recarga_magia", "vida", "dano", "firme", "prot"]


## Junta os efeitos de todas as partes. Marca: inteira na peça principal, um terço nas outras.
static func efeitos(it: Dictionary) -> Dictionary:
	var f := familia(it.family)
	var r := {}
	var pôr := func(k: String, v: Variant, peso: float) -> void:
		if v is String:
			if not r.has(k):
				r[k] = v
		elif k in ["zoom", "ciclo", "mag", "auto", "splash", "grav", "quieto"]:
			r[k] = v
		elif k in ["tiros", "rajada"]:
			r[k] = maxf(r.get(k, 1.0), v)
		elif k in SOMAM and not (k == "prot" and v < 2.0):
			r[k] = r.get(k, 0.0) + v * peso
		elif k == "prot":
			r.prot_x = r.get("prot_x", 1.0) * pow(v, peso)
		else:
			r[k] = r.get(k, 1.0) * pow(v, peso)
	for s in f.slots:
		for k in forma(s, it.parts[s]).mods:
			pôr.call(k, forma(s, it.parts[s]).mods[k], 1.0)
		for k in marca(it.parts[s]).mods:
			pôr.call(k, marca(it.parts[s]).mods[k], 1.0 if s == f.main else 1.0 / 3.0)
	for m in modulos(it):
		for k in m.mods:
			pôr.call(k, m.mods[k], 1.0)
	return r


## Registro de arma no formato do catálogo, com os números calculados das partes. `cat`: dados do catálogo.
static func arma(it: Dictionary, cat: Dictionary) -> Dictionary:
	var f := familia(it.family)
	var m := efeitos(it)
	var base: Dictionary = {}
	for w in cat.weapons:
		if w.id == f.base:
			base = w
	var a := {"id": "weapon.forja_" + it.uid, "name": it.name, "model": f.model[it.theme], "arc_deg": 20, "kind": "melee", "rarity": it.rarity,
		"color": marca(it.parts[f.main]).colors.luz, "build": {"family": it.family, "theme": it.theme, "parts": it.parts.duplicate()}}
	var poder := clampf(m.get("poder", 1.0), 0.9, 1.12)
	if f.group == "corpo":
		if base.has("hits"):
			a.hits = base.hits      # área ou alvo único, como a arma de base da família
		var t0: float = base.windup_s + base.active_s + base.recovery_s
		var t := t0 * clampf(m.get("ritmo", 1.0), 0.55, 1.6)
		a.reach_m = snappedf(clampf(base.reach_m * m.get("alcance", 1.0), f.reach[0], f.reach[1]), 0.01)
		a.arc_deg = roundf(clampf(base.arc_deg * m.get("arco", 1.0), f.arc[0], f.arc[1]))
		a.active_s = base.active_s
		a.windup_s = snappedf(maxf((t - a.active_s) * base.windup_s / (t0 - a.active_s) * m.get("prep", 1.0), 0.1), 0.001)
		a.recovery_s = snappedf(maxf(t - a.active_s - a.windup_s, 0.12), 0.001)
		# Alcançar mais longe ou mais largo custa dano: nenhuma soma de peças é melhor em tudo.
		a.damage = maxf(roundf(EdicaoArma.dps(base) * poder * sqrt(base.reach_m / a.reach_m) * pow(base.arc_deg / a.arc_deg, 0.15) * (a.windup_s + a.active_s + a.recovery_s)), 1.0)
		if base.has("guard") or m.has("guarda"):
			var g: Dictionary = base.get("guard", {"arc_deg": cat.combat.guard_arc_deg, "damage_factor": cat.combat.guard_damage_factor})
			a.guard = {"arc_deg": roundf(clampf(g.arc_deg * m.get("arcog", 1.0), 60, 300)), "damage_factor": snappedf(clampf(g.damage_factor * m.get("guarda", 1.0), 0.1, 0.75), 0.01)}
	else:
		a.kind = "projectile"
		var ciclo: float = maxf(m.ciclo * clampf(m.get("ritmo", 1.0), 0.6, 1.5), 0.09)
		a.mag = int(clampf(roundf(m.mag * m.get("pente", 1.0)), 1, 80))
		a.reload_s = snappedf(clampf(f.reload * m.get("recarga", 1.0), 0.4, 3.5), 0.01)
		if int(a.mag) == 1:
			ciclo = maxf(ciclo - 0.3, 0.3)
		var rajada := int(m.get("rajada", 1))
		a.active_s = 0.04 if rajada == 1 else snappedf(0.07 * rajada, 0.001)
		a.windup_s = snappedf(clampf(ciclo * 0.22 * m.get("prep", 1.0), 0.03, 0.4), 0.001)
		a.recovery_s = snappedf(maxf(ciclo - a.windup_s - a.active_s, 0.03), 0.001)
		a.reach_m = roundf(clampf(base.reach_m * m.get("alcance", 1.0), f.reach[0], f.reach[1]))
		if rajada > 1:
			a.burst = rajada
		a.shots = int(m.get("tiros", 1))
		a.spread_deg = snappedf(clampf((1.1 if a.shots == 1 else 1.6) * m.get("disp", 1.0), 0.05, 9.0), 0.01)
		a.auto = m.has("auto")
		a.kick = snappedf(clampf(0.6 * m.get("coice", 1.0) * sqrt(ciclo / 0.4), 0.1, 2.5), 0.01)
		a.zoom_fov = m.get("zoom", 45.0)
		var proj: Dictionary = base.projectile.duplicate()
		proj.speed_mps = roundf(clampf(proj.speed_mps * m.get("vel", 1.0), 14, 140))
		proj.radius_m = snappedf(clampf(proj.radius_m * m.get("calibre", 1.0), 0.05, 0.6), 0.01)
		if m.has("grav"):
			proj.gravity = m.grav
		if m.has("splash"):
			proj.merge({"splash_m": m.splash, "splash_factor": 0.5})
		a.projectile = proj
		var por_tiro: float = _ciclo(a) + a.reload_s / maxf(floorf(a.mag / float(rajada)), 1.0)
		var explode: float = 0.85 if m.has("splash") else 1.0
		var dano: float = f.dps * poder * explode * por_tiro / (a.shots * rajada)
		if dano < 3.0:  # abaixo disto o arredondamento distorce: atira um pouco mais devagar
			a.recovery_s = snappedf(a.recovery_s + por_tiro * (3.0 / dano - 1.0), 0.001)
			dano = 3.0
		a.damage = roundf(dano)
		if m.has("quieto"):
			a.quiet = true
	if absf(m.get("passo", 0.0)) >= 0.5:
		a.move_pct = snappedf(clampf(m.passo, -12.0, 12.0), 0.1)
	if m.get("energia", 0.0) != 0.0:
		a.energy = roundf(clampf(m.energia, 0.0, 30.0))
	if m.get("regen", 0.0) != 0.0:
		a.energy_regen = snappedf(clampf(m.regen, 0.0, 3.0), 0.01)
	if m.has("modo"):
		a.modes = [m.modo]
	if it.passive != "":
		a.passive = it.passive
	if it.active != "":
		a.active = it.active
	for mo in modulos(it):
		if mo.has("element"):
			a.elements = a.get("elements", []) + [mo.element]
			a.build.mods = a.build.get("mods", []) + [mo.id]
			a.color = mo.color
		if mo.has("part") and a.build.parts.has(mo.part[0]):  # a peça do módulo aparece no lugar da original, com a mesma marca
			var troca: String = "%s@%s" % [mo.part[1], String(a.build.parts[mo.part[0]]).get_slice("@", 1)]
			if componentes(mo.part[0], it.theme).has(troca):
				a.build.parts[mo.part[0]] = troca
	return a


static func _ciclo(a: Dictionary) -> float:
	return a.windup_s + a.active_s + a.recovery_s


## Dano por segundo, contando a recarga.
static func dps(a: Dictionary) -> float:
	if a.kind == "melee":
		return a.damage / _ciclo(a)
	var r := float(a.get("burst", 1))
	return a.damage * a.get("shots", 1) * r / (_ciclo(a) + a.get("reload_s", 0.0) / maxf(floorf(a.get("mag", 1) / r), 1.0))


## A mesma arma no outro modo de uso. O primeiro modo (0) é o normal.
static func no_modo(a: Dictionary, qual: int) -> Dictionary:
	if qual <= 0 or not a.has("modes") or qual > a.modes.size():
		return a
	var m: Dictionary = dados().modes[a.modes[qual - 1]]
	var r: Dictionary = a.duplicate(true)
	r.mode = a.modes[qual - 1]
	if m.has("melee"):
		for k in ["projectile", "mag", "reload_s", "burst", "shots", "spread_deg", "auto", "zoom_fov", "kick"]:
			r.erase(k)
		r.merge(m.melee, true)
		r.kind = "melee"
		return r
	var ciclo := _ciclo(a)
	if m.has("projectile"):
		r.projectile = m.projectile.duplicate()
		r.kind = "projectile"
	r.damage *= m.get("damage", 1.0)
	if m.has("damage_abs"):
		r.damage = m.damage_abs
	r.reach_m = m.get("reach_abs", r.reach_m * m.get("reach", 1.0))
	r.arc_deg = m.get("arc_abs", r.arc_deg)
	for k in ["auto", "shots", "burst"]:
		if m.has(k):
			r[k] = m[k]
	if r.has("spread_deg"):
		r.spread_deg = m.get("spread_abs", r.spread_deg * m.get("spread", 1.0))
	if r.has("projectile") and not m.has("projectile"):
		r.projectile.speed_mps = minf(r.projectile.speed_mps * m.get("speed", 1.0), 160.0)
		r.projectile.radius_m = minf(r.projectile.radius_m * m.get("radius", 1.0), 0.8)
		if m.has("splash"):
			r.projectile.merge({"splash_m": m.splash, "splash_factor": 0.5}, true)
	r.ammo = int(m.get("ammo", 1))
	# Tempos: a janela de uma rajada precisa caber todos os tiros.
	if int(r.get("burst", 1)) > 1:
		r.active_s = 0.07 * int(r.burst)
	elif r.kind == "projectile":
		r.active_s = 0.04
	var alvo: float = maxf(ciclo * m.get("cycle", 1.0), m.get("cycle_min", 0.09))
	r.windup_s = m.get("windup_abs", maxf(a.windup_s * alvo / ciclo, 0.03))
	r.recovery_s = maxf(alvo - r.active_s - (0.0 if m.has("windup_abs") else r.windup_s), 0.03)
	if m.has("keep_dps"):
		var por_tiro: float = _ciclo(r) + r.get("reload_s", 0.0) / maxf(r.get("mag", 1), 1.0)
		r.damage = dps(a) * m.keep_dps * por_tiro
	r.damage = maxf(roundf(r.damage), 1.0)
	return r


## O que uma armadura ou relíquia dá: {prot, passo, energia, regen, resist, magia, recarga_magia, vida, dano, esquiva, firme}.
static func vestir(it: Dictionary) -> Dictionary:
	var m := efeitos(it)
	var r := {}
	for k in SOMAM:
		if absf(m.get(k, 0.0)) > 0.001:
			r[k] = snappedf(m[k] * (m.get("prot_x", 1.0) if k == "prot" else 1.0), 0.1)
	if m.has("esquiva"):
		r.esquiva = snappedf(m.esquiva, 0.01)
	return r


## Soma das peças vestidas, com tetos para ninguém virar parede.
const TETOS := {"prot": 75.0, "passo": 14.0, "energia": 60.0, "regen": 5.0, "resist": 15.0, "magia": 18.0, "recarga_magia": 30.0, "vida": 30.0, "dano": 12.0, "firme": 60.0}


static func somar(itens: Array) -> Dictionary:
	var r := {"esquiva": 1.0}
	for it in itens:
		var v := vestir(it)
		for k in v:
			if k == "esquiva":
				r.esquiva *= v[k]
			else:
				r[k] = r.get(k, 0.0) + v[k]
	for k in TETOS:
		if r.has(k):
			r[k] = minf(r[k], TETOS[k])
	r.esquiva = maxf(r.esquiva, 0.6)
	return r


# --- Preço ---

static func preco(it: Dictionary) -> int:
	var e: Dictionary = dados().economy
	var p := 0.0
	for s in it.parts:
		p += e.piece * marca(it.parts[s]).mods.get("preco", 1.0)
	p *= raridade(it.rarity).price
	for mo in modulos(it):
		p += e.module * mo.price
	if it.passive != "":
		p += e.passive
	if it.active != "":
		p += e.active
	return roundi(p)


# --- Texto ---

const TXT := {"passo": "%+.0f%% de velocidade", "energia": "%+.0f de energia", "regen": "%+.1f de energia por segundo", "resist": "recebe %.0f%% menos dano", "magia": "%+.0f%% de dano mágico", "recarga_magia": "magias %.0f%% mais rápidas",
	"vida": "%+.0f de vida", "dano": "%+.0f%% de dano", "firme": "é empurrado %.0f%% menos", "prot": "%+.0f de proteção"}


## Linhas curtas com o que a peça faz, para as fichas.
static func ficha(it: Dictionary, cat: Dictionary) -> PackedStringArray:
	var l := PackedStringArray()
	if e_arma(it):
		var a := arma(it, cat)
		if a.kind == "melee":
			l.append("Dano %d  ·  golpe a cada %.2f s  ·  alcance %.1f m  ·  arco %.0f°  ·  %s" % [a.damage, _ciclo(a), a.reach_m, a.arc_deg, "acerta todos na área" if Regras.em_area(a) else "acerta um alvo"])
			if a.has("guard"):
				l.append("Guarda: deixa passar %.0f%% do dano" % (a.guard.damage_factor * 100.0))
		else:
			l.append("Dano %s  ·  %.1f tiros por segundo%s  ·  alcance %.0f m" % [str(int(a.damage)) if a.shots == 1 else "%d × %d" % [a.shots, a.damage], a.get("burst", 1) / _ciclo(a), " (automática)" if a.auto else "", a.reach_m])
			l.append("Pente de %d  ·  recarga em %.1f s  ·  zoom de %.1f×" % [a.mag, a.reload_s, 70.0 / a.zoom_fov])
		for m in a.get("modes", []):
			l.append("Outro modo (Z): %s. %s" % [dados().modes[m].name, dados().modes[m].text])
		var extra := PackedStringArray()
		for k in [["move_pct", "passo"], ["energy", "energia"], ["energy_regen", "regen"]]:
			if a.has(k[0]):
				extra.append(TXT[k[1]] % a[k[0]])
		if not extra.is_empty():
			l.append(", ".join(extra))
	else:
		var v := vestir(it)
		var p := PackedStringArray()
		for k in TXT:
			if v.has(k) and absf(v[k]) >= (0.1 if k == "regen" else 0.5):
				p.append(TXT[k] % v[k])
		if v.has("esquiva") and v.esquiva < 0.995:
			p.append("esquiva volta %.0f%% antes" % ((1.0 - v.esquiva) * 100.0))
		l.append(", ".join(p))
	for mo in modulos(it):
		l.append("%s: %s" % [mo.name, mo.text])
	if it.passive != "":
		l.append("Passiva: " + achar("passives", it.passive).text)
	if it.active != "":
		var at := achar("actives", it.active)
		l.append("Ativa (%s): %s, a cada %.0f s" % ["V" if e_arma(it) else "C", at.name, at.cooldown_s])
	return l


# --- Dentro de uma partida ---

## Põe armas forjadas no catálogo da partida e nas tabelas de saque de cada tema.
static func semear(cat: Dictionary, semente: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semente * 7919 + 17
	var feitas := {}
	for t in cat.themes:
		if not t.include.is_empty():
			continue
		var l := []
		var proprias := minhas().filter(func(i): return i.theme == curto(t.id) and e_arma(i))
		for k in int(dados().economy.br_weapons):
			var it: Dictionary = proprias[k].duplicate() if k < mini(proprias.size(), 8) else sortear(r, t.id, {}, 0.25)
			it.uid = "s" + it.uid
			var a := arma(it, cat)
			cat.weapons.append(a)
			l.append(a)
			t.weapons.append(a.id)
		feitas[t.id] = l
		var tabelas := {}
		for x in t.loot:
			tabelas[x["to"]] = true
		for id in tabelas if not tabelas.is_empty() else {"loot.comum": true, "loot.armas": true}:
			for tab in cat.loot_tables:
				if tab.id == id and tab.entries.any(func(e): return e.ref.begins_with("weapon.")):
					var total := 0.0
					for e in tab.entries:
						if e.ref.begins_with("weapon."):
							total += e.weight
							e.weight *= 0.45
					for a in l:
						tab.entries.append({"ref": a.id, "weight": total * 0.55 / l.size(), "qty": 1})


# --- Peças guardadas pelo jogador fora da jornada ---

static var pasta := "user://"


static func minhas() -> Array:
	var c := pasta.path_join("forja.json")
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(c)) if FileAccess.file_exists(c) else []
	return j.filter(func(i): return i is Dictionary and i.has_all(["uid", "family", "theme", "rarity", "parts", "passive", "active", "name"]) and problema(i) == "") if j is Array else []


static func minha(uid: String) -> Dictionary:
	for i in minhas():
		if i.uid == uid:
			return i
	return {}


static func _gravar(l: Array) -> void:
	var f := FileAccess.open(pasta.path_join("forja.json"), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(l, " "))


static func guardar_minha(it: Dictionary) -> void:
	_gravar(minhas().filter(func(i): return i.uid != it.uid) + [it])


static func apagar_minha(uid: String) -> void:
	_gravar(minhas().filter(func(i): return i.uid != uid))
