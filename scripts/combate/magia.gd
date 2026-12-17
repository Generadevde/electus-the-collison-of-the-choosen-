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
	return achar(regras if not regras.is_empty() else _vigentes(), "elements", m.recipe.element)


## Números do toque, ou vazio se a magia não tiver esse toque.
static func toque(m: Dictionary, nome: String) -> Dictionary:
	if not m.has("recipe") or m.recipe.touch != "touch." + nome:
		return {}
	return achar(_vigentes(), "touches", m.recipe.touch).get("params", {})


static func problemas(m: Dictionary, regras: Dictionary) -> PackedStringArray:
	var e := PackedStringArray()
	var r: Dictionary = m.recipe
	var f := achar(regras, "forms", r.form)
	if f.is_empty() or achar(regras, "elements", r.element).is_empty():
		e.append("%s: receita com elemento ou forma que não existe" % m.id)
	elif r.touch != "" and (not f.touches.has(r.touch) or achar(regras, "touches", r.touch).is_empty()):
		e.append("%s: o toque %s não combina com %s" % [m.id, r.touch, f.name])
	elif f.operation != m.operation:
		e.append("%s: operação diferente da forma" % m.id)
	return e


## Campos calculados: operação, custo, recarga, preparação, cor e o bloco da operação.
static func compor(receita: Dictionary, regras: Dictionary) -> Dictionary:
	var f := achar(regras, "forms", receita.form)
	var el := achar(regras, "elements", receita.element)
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
		"cost": roundf(lerpf(f.cost[0], f.cost[1], p) * t.get("cost_factor", 1.0)),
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
		s += " " + bonus_em_texto(achar(regras, "elements", r.element).boon, m[m.operation].strength)
	else:
		s += " " + achar(regras, "elements", r.element).text
	var pr: Dictionary = achar(regras, "elements", r.element).params
	if m.operation == "wall":
		s += " Barra gente e tiros, e quebra se apanhar." if pr.get("solid", 0) > 0 else " Dá para atravessar, mas dói."
	if r.touch != "":
		s += " " + achar(regras, "touches", r.touch).text
	return s
