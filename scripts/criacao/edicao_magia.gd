class_name EdicaoMagia
extends RefCounted
## Magia em edição: forma-base mais até dois efeitos, aplicados em ordem (três no total).

const FORMAS := [["Projétil", "projectile"], ["Pulso em volta", "pulse"], ["Domo", "shield"]]
const EFEITOS := [["Nenhum", ""], ["Dano", "damage"], ["Cura", "heal"], ["Escudo", "shield"], ["Empurrão", "push"], ["Avanço", "dash"], ["Lentidão", "slow"]]
## campo -> [rótulo, mínimo, máximo, passo, formato]
const CAMPOS := {
	"projectile": [["damage", "Dano", 0, 60, 1, "%.0f"], ["speed_mps", "Velocidade", 8, 60, 1, "%.0f m/s"], ["reach_m", "Alcance", 5, 60, 1, "%.0f m"], ["splash_m", "Raio da explosão", 0, 6, 0.1, "%.1f m"], ["gravity", "Queda", 0, 15, 0.5, "%.1f"]],
	"pulse": [["radius_m", "Raio", 1, 10, 0.1, "%.1f m"], ["push_m", "Empurrão", 0.1, 10, 0.1, "%.1f m"], ["damage", "Dano", 0, 60, 1, "%.0f"]],
	"shield": [["amount", "Absorve", 5, 150, 1, "%.0f"], ["duration_s", "Duração", 1, 15, 0.5, "%.1f s"], ["radius_m", "Alcança aliados até", 0, 12, 0.5, "%.1f m"]]}
const GERAIS := [["cost", "Custo de energia", 1, "%.0f"], ["cooldown_s", "Recarga", 0.5, "%.1f s"], ["cast_s", "Preparação", 0.05, "%.2f s"]]
const LIVRE := {"cost": [0, 100], "cooldown_s": [0.5, 60], "cast_s": [0.05, 3]}
## efeito -> [rótulo do valor, mínimo, máximo, formato, usa duração]
const VALORES := {"damage": ["Dano", 1, 60, "%.0f", false], "heal": ["Cura", 1, 80, "%.0f", false], "shield": ["Absorve", 5, 100, "%.0f", true],
	"push": ["Distância", 1, 10, "%.0f m", false], "dash": ["Distância", 2, 12, "%.0f m", false], "slow": ["Menos velocidade", 10, 80, "%.0f%%", true]}
const PADRAO := {
	"projectile": {"damage": 20, "speed_mps": 24, "radius_m": 0.25, "gravity": 0, "reach_m": 40, "splash_m": 2.0, "splash_factor": 0.5},
	"pulse": {"radius_m": 4, "push_m": 3, "damage": 8}, "shield": {"amount": 35, "duration_s": 5, "radius_m": 4}}

var doc: Dictionary
var magia: Dictionary
var salvo := true


static func nova(nome: String) -> EdicaoMagia:
	var e := EdicaoMagia.new()
	e.magia = {"id": "spell." + Criacoes.novo_id("magia"), "name": nome, "text": "", "operation": "projectile", "cost": 35, "cooldown_s": 5, "cast_s": 0.35, "color": "#a25bff",
		"projectile": PADRAO.projectile.duplicate(), "effects": [], "vfx": [], "balance": "equilibrado"}
	e.doc = Criacoes.nova("magia", nome, e.magia)
	return e


## Magia montada por elemento, forma, toque e força.
static func por_receita() -> EdicaoMagia:
	var e := nova("Bola de Fogo")
	e.magia.erase("projectile")
	e.magia.recipe = {"element": "element.fogo", "form": "form.projetil", "touch": "", "power": 0.4}
	e._compor()
	return e


## Troca uma magia do modo antigo por uma de receita, com o mesmo nome e o mesmo registro.
func refazer() -> void:
	magia.recipe = {"element": "element.fogo", "form": "form.projetil", "touch": "", "power": 0.4}
	magia.effects = []
	magia.vfx = []
	magia.balance = "equilibrado"
	_compor()
	salvo = false


func nome_sugerido() -> String:
	return Magia.elemento(magia, doc.magic).get("names", {}).get(magia.operation, "Minha magia")


## Troca uma parte da receita. O nome acompanha enquanto for o sugerido.
func receita(campo: String, v: Variant) -> void:
	var sugerido: bool = magia.name == nome_sugerido()
	magia.recipe[campo] = v
	if magia.recipe.get("element2", "") in ["", magia.recipe.element]:
		magia.recipe.erase("element2")
	if not Magia.achar(doc.magic, "forms", magia.recipe.form).touches.has(magia.recipe.touch):
		magia.recipe.touch = ""
	_compor()
	if sugerido:
		renomear(nome_sugerido())
	salvo = false


func sortear() -> void:
	magia.name = nome_sugerido()
	var f: Dictionary = doc.magic.forms.pick_random()
	magia.recipe = {"element": doc.magic.elements.pick_random().id, "form": f.id, "touch": (f.touches + [""]).pick_random(), "power": snappedf(randf_range(0.15, 0.85), 0.05)}
	_compor()
	renomear(nome_sugerido())


func _compor() -> void:
	for op in ["projectile", "pulse", "shield", "cone", "zone", "wall", "dash", "beam", "rain", "trap", "summon", "turret", "totem", "passive"]:
		magia.erase(op)
	magia.merge(Magia.compor(magia.recipe, doc.magic), true)
	magia.text = Magia.achar(doc.magic, "forms", magia.recipe.form).text


static func de_doc(d: Dictionary) -> EdicaoMagia:
	var e := EdicaoMagia.new()
	e.doc = d
	for m in d.spells:
		if m.id == d.creation.target:
			e.magia = m
	return e


## Quanto a magia faz, somando a forma e os efeitos com os pesos do catálogo.
static func poder(m: Dictionary, regras: Dictionary) -> float:
	var w: Dictionary = regras.weights
	var b: Dictionary = m[m.operation]
	var p := 0.0
	match m.operation:
		"projectile": p = b.damage * w.damage + b.splash_m * w.splash + b.speed_mps * w.speed
		"pulse": p = b.damage * w.damage * 1.5 + b.radius_m * w.radius + b.push_m * w.push
		"shield": p = b.amount * w.shield + b.radius_m * w.radius
	for e in m.get("effects", []):
		var v: float = e.value * w[e.type]
		if e.type == "slow":
			v = e.value / 50.0 * e.duration_s * w.slow
		p += v * (0.6 if e.requires != "" else 1.0)
	return p


static func orcamento(m: Dictionary, regras: Dictionary) -> float:
	return m.cost * regras.per_cost + m.cooldown_s * regras.per_cooldown


static func problemas(m: Dictionary, regras: Dictionary) -> PackedStringArray:
	var e := PackedStringArray()
	if m.has("recipe") or m.get("balance", "livre") != "equilibrado":
		return e
	for k in ["cost", "cooldown_s", "cast_s"]:
		if m[k] < regras[k][0] - 0.0001 or m[k] > regras[k][1] + 0.0001:
			e.append("%s.%s: fora do modo equilibrado (%s a %s)" % [m.id, k, regras[k][0], regras[k][1]])
	if poder(m, regras) > orcamento(m, regras) + 0.0001:
		e.append("%s: forte demais para o custo e a recarga (%.0f de %.0f)" % [m.id, poder(m, regras), orcamento(m, regras)])
	return e


func forma(op: String) -> void:
	magia.erase(magia.operation)
	magia.operation = op
	magia[op] = PADRAO[op].duplicate()
	salvo = false


func definir(campo: String, v: float) -> void:
	magia[magia.operation][campo] = snappedf(v, 0.001)
	salvo = false


func geral(campo: String, v: float) -> void:
	magia[campo] = snappedf(v, 0.001)
	salvo = false


func faixa(campo: String) -> Array:
	return LIVRE[campo] if magia.balance == "livre" else doc.spell_rules[campo]


func modo_livre(sim: bool) -> void:
	magia.balance = "livre" if sim else "equilibrado"
	if magia.has("recipe"):
		_compor()  # volta aos números da receita
		salvo = false
		return
	for g in GERAIS:
		geral(g[0], clampf(magia[g[0]], faixa(g[0])[0], faixa(g[0])[1]))


## Troca o efeito da posição i (0 ou 1). Tipo vazio remove, e o seguinte sobe.
func efeito(i: int, tipo: String) -> void:
	var l: Array = magia.effects
	if tipo == "":
		if i < l.size():
			l.remove_at(i)
	else:
		var v: Array = VALORES[tipo]
		var novo := {"type": tipo, "value": roundf(lerpf(v[1], v[2], 0.25)), "duration_s": 3 if v[4] else 0, "target": "self" if tipo in ["heal", "dash", "shield"] else "hit", "requires": ""}
		if i < l.size():
			l[i] = novo
		else:
			l.append(novo)
	salvo = false


## Liga um efeito visual à base dele. id vazio volta ao padrão.
func visual(base: String, id: String) -> void:
	trocar_vfx(magia, doc, base, id)
	salvo = false


static func trocar_vfx(reg: Dictionary, d: Dictionary, base: String, id: String) -> void:
	var de := {}
	for v in d.vfx:
		de[v.id] = v.base
	reg.vfx = reg.get("vfx", []).filter(func(x): return de.get(x) != base)
	if id != "":
		reg.vfx.append(id)


func renomear(nome: String) -> void:
	if nome.strip_edges() != "":
		magia.name = nome.strip_edges()
		doc.creation.name = magia.name
		salvo = false


func salvar() -> PackedStringArray:
	var e := Criacoes.salvar(doc)
	salvo = e.is_empty()
	return e
