class_name EdicaoArma
extends RefCounted
## Arma em edição, sem cena. Os limites do modo equilibrado vêm de weapon_classes, no catálogo.

const CAMPOS := [["damage", "Dano", 1.0, "%.0f"], ["windup_s", "Preparo", 0.01, "%.2f s"], ["active_s", "Janela ativa", 0.01, "%.2f s"],
	["recovery_s", "Recuperação", 0.01, "%.2f s"], ["reach_m", "Alcance", 0.1, "%.1f m"], ["arc_deg", "Arco", 1.0, "%.0f°"]]
## Faixas do modo livre: só o que o esquema aceita e o jogo mostra bem.
const LIVRE := {"damage": [1, 100], "windup_s": [0.05, 2], "active_s": [0.02, 1], "recovery_s": [0.05, 3], "reach_m": [0.5, 8], "arc_deg": [10, 180]}

var doc: Dictionary
var arma: Dictionary
var salvo := true


static func nova(nome: String, classe_id := "class.lamina") -> EdicaoArma:
	var cat := Catalogo.carregar()
	var e := EdicaoArma.new()
	var reg := _da_classe(cat, cat.item(classe_id))
	reg.id = "weapon." + Criacoes.novo_id("arma")
	reg.name = nome
	e.doc = Criacoes.nova("arma", nome, reg)
	e.arma = reg
	return e


static func de_doc(d: Dictionary) -> EdicaoArma:
	var e := EdicaoArma.new()
	e.doc = d
	for w in d.weapons:
		if w.id == d.creation.target:
			e.arma = w
	return e


static func _da_classe(cat: Catalogo, c: Dictionary) -> Dictionary:
	var reg: Dictionary = cat.arma(c.base).duplicate(true)
	reg["class"] = c.id
	reg.balance = "equilibrado"
	return reg


func classe() -> Dictionary:
	for c in doc.weapon_classes:
		if c.id == arma.get("class", ""):
			return c
	return doc.weapon_classes[0]


## Troca a classe e volta aos números da base dela; mantém id, nome, cor e o modo.
func trocar_classe(id: String) -> void:
	var guardar := {"id": arma.id, "name": arma.name, "balance": arma.get("balance", "equilibrado")}
	if arma.has("color"):
		guardar.color = arma.color
	var cat := Catalogo.de_dicionario(Catalogo.carregar().dados)
	var nova_arma := _da_classe(cat, cat.item(id))
	arma.clear()
	arma.merge(nova_arma)
	arma.merge(guardar, true)
	salvo = false


func faixa(campo: String) -> Array:
	var f: Array = classe().limits[campo]
	if arma.get("balance") != "livre":
		return f
	var l: Array = LIVRE[campo]
	return [minf(l[0], f[0]), maxf(l[1], f[1])]


func definir(campo: String, v: float) -> void:
	var f := faixa(campo)
	arma[campo] = snappedf(clampf(v, f[0], f[1]), 0.001)
	salvo = false


## Voltar ao equilibrado traz cada valor para dentro da faixa.
func modo_livre(sim: bool) -> void:
	arma.balance = "livre" if sim else "equilibrado"
	for c in CAMPOS:
		definir(c[0], arma[c[0]])


func renomear(nome: String) -> void:
	if nome.strip_edges() != "":
		arma.name = nome.strip_edges()
		doc.creation.name = arma.name
		salvo = false


static func dps(w: Dictionary) -> float:
	return w.damage / maxf(w.windup_s + w.active_s + w.recovery_s, 0.01)


static func problemas(w: Dictionary, c: Dictionary) -> PackedStringArray:
	var e := PackedStringArray()
	if w.get("balance", "equilibrado") == "livre":
		return e
	for k in c.limits:
		var f: Array = c.limits[k]
		if w[k] < f[0] - 0.000001 or w[k] > f[1] + 0.000001:
			e.append("%s.%s: fora do modo equilibrado (%s a %s)" % [w.id, k, f[0], f[1]])
	if dps(w) > c.dps_max + 0.000001:
		e.append("%s: dano por segundo %.1f, acima do limite %.0f do modo equilibrado" % [w.id, dps(w), c.dps_max])
	return e


func salvar() -> PackedStringArray:
	var e := Criacoes.salvar(doc)
	salvo = e.is_empty()
	return e
