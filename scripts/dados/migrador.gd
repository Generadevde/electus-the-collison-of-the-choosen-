class_name Migrador
extends RefCounted
## Traz catálogos antigos para a versão atual, um passo por versão. Nunca altera o arquivo original.


static func migrar(d: Dictionary) -> Dictionary:
	if int(d.get("schema_version", 0)) == 1:
		d = _1_para_2(d)
	if int(d.get("schema_version", 0)) == 2:
		# Novos: queda aérea em combat; creation, terrain e color são opcionais.
		d.combat = _padrao().combat.merged(d.get("combat", {}), true)
		d.schema_version = 3
	if int(d.get("schema_version", 0)) == 3:
		if not d.has("weapon_classes"):
			d.weapon_classes = _padrao().weapon_classes
		d.combat = _padrao().combat.merged(d.get("combat", {}), true)
		d.schema_version = 4
	if int(d.get("schema_version", 0)) == 4:
		d.combat = _padrao().combat.merged(d.get("combat", {}), true)
		var novas := []
		for s in d.get("spells", []):
			if s.has("operation"):
				novas.append(s)
				continue
			# A versão 4 só tinha o empurrão.
			novas.append({"id": s.id, "name": s.name, "text": "", "operation": "pulse", "cost": 35, "cooldown_s": s.cooldown_s, "cast_s": 0.25,
				"color": "#3fd9c2", "pulse": {"radius_m": s.radius_m, "push_m": s.push_m, "damage": 0}})
		var tem := novas.map(func(x): return x.id)
		for s in _padrao().spells:
			if not tem.has(s.id):
				novas.append(s)
		d.spells = novas
		d.schema_version = 5
	if int(d.get("schema_version", 0)) == 5:
		if not d.has("match_modes"):
			d.match_modes = _modos_para(d, _padrao().match_modes)
		if not d.bot_profiles.any(func(x): return x.id == "profile.suporte"):
			d.bot_profiles.append_array(_padrao().bot_profiles.filter(func(x): return x.id == "profile.suporte"))
		d.schema_version = 6
	if int(d.get("schema_version", 0)) == 6:
		# Temas e o que eles usam entram juntos; nada do arquivo antigo é trocado.
		var novo := _padrao()
		for g in ["weapons", "items", "loot_tables", "weapon_classes", "themes"]:
			if not d.has(g):
				d[g] = []
			var tem := {}
			for x in d[g]:
				tem[x.id] = true
			for x in novo[g]:
				if not tem.has(x.id):
					d[g].append(x)
		d.schema_version = 7
	if int(d.get("schema_version", 0)) == 7:
		if not d.has("character_rules"):
			d.character_rules = _padrao().character_rules
		d.schema_version = 8
	if int(d.get("schema_version", 0)) == 8:
		for g in ["vfx", "spell_rules", "progression"]:
			if not d.has(g):
				d[g] = _padrao()[g]
		d.schema_version = 9
	if int(d.get("schema_version", 0)) == 9:
		d.schema_version = 10  # só campos novos opcionais
	if int(d.get("schema_version", 0)) == 10:
		# Andares, peças de cenário novas e clima. O que o arquivo já tem fica como está.
		var novo := _padrao()
		d.combat = novo.combat.merged(d.get("combat", {}), true)
		if not d.has("weathers"):
			d.weathers = novo.weathers
		if not d.has("modules"):
			d.modules = []
		var tem_mod := {}
		for x in d.modules:
			tem_mod[x.id] = true
		d.modules.append_array(novo.modules.filter(func(x): return not tem_mod.has(x.id)))
		d.schema_version = 11
	if int(d.get("schema_version", 0)) == 11:
		# Objetos leves passam a quebrar.
		var novo := _padrao()
		d.combat = novo.combat.merged(d.get("combat", {}), true)
		for x in d.modules:
			for y in novo.modules:
				if y.id == x.id and y.has("hp") and not x.has("hp"):
					x.hp = y.hp
					x.debris = y.debris
		d.schema_version = 12
	if int(d.get("schema_version", 0)) == 12:
		# Magias por receita: elementos, formas e toques.
		var novo := _padrao()
		d.magic = novo.magic
		var tem_magia := {}
		for x in d.get("spells", []):
			tem_magia[x.id] = true
		d.spells = d.get("spells", []) + novo.spells.filter(func(x): return x.has("recipe") and not tem_magia.has(x.id))
		d.schema_version = 13
	if d.has("magic") and not d.magic.has("blend"):  # criações de antes da mistura de elementos
		d.magic.blend = _padrao().magic.blend
	return d


## Modos padrão apontando só para o que o catálogo antigo tem.
static func _modos_para(d: Dictionary, modos: Array) -> Array:
	var tem := func(grupo: String, id: String) -> bool: return d.get(grupo, []).any(func(x): return x.id == id)
	for m in modos.filter(func(x): return not x.has("waves")):
		if not tem.call("maps", m.map):
			m.map = d.maps[0].id
		if not tem.call("actors", m.actor):
			m.actor = d.actors[0].id
		if not tem.call("zones", m.zone):
			m.zone = ""
		m.weapons = m.weapons.filter(func(w): return tem.call("weapons", w))
	return modos.filter(func(x): return not x.has("waves"))  # as ondas usam atores que a versão antiga não tem


## Copia do catálogo padrão os grupos que a versão antiga não tinha.
static func _padrao() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Catalogo.CAMINHO_PADRAO))


static func _1_para_2(d: Dictionary) -> Dictionary:
	var base := _padrao()
	if not d.has("combat"):
		d.combat = {}
	d.combat = base.combat.merged(d.combat, true)
	for w in d.get("weapons", []):
		w.kind = w.get("kind", "melee")
		w.model = w.get("model", "martelo" if w.get("damage", 0) >= 40 else "espada")
	var tem: Array = d.get("weapons", []).map(func(w): return w.get("id", ""))
	for w in base.weapons:
		if not tem.has(w.id):
			d.weapons.append(w)
	for a in d.get("actors", []):
		a.armor = a.get("armor", 0)
		a.armor_max = a.get("armor_max", 100)
	for g in ["items", "modules", "loot_tables", "zones", "difficulties", "bot_profiles"]:
		if not d.has(g):
			d[g] = base[g]
	for m in d.get("maps", []):
		for par in [["floor", "pedra"], ["border", "muro"], ["modules", []], ["loot_points", []], ["areas", []], ["paths", []]]:
			if not m.has(par[0]):
				m[par[0]] = par[1]
	d.schema_version = 2
	return d
