class_name EdicaoPersonagem
extends RefCounted
## Personagem em edição, sem cena: registro de `actors` com modelo, cores, perfil e ficha.

const CAMPOS := [["hp", "Vida", 5.0, "%.0f"], ["speed_mps", "Velocidade", 0.05, "%.2f m/s"], ["armor", "Proteção inicial", 5.0, "%.0f"]]
const LIVRE := {"hp": [10, 500], "speed_mps": [2.0, 9.0], "armor": [0, 300]}

var doc: Dictionary
var ficha: Dictionary
var salvo := true


static func nova(nome: String) -> EdicaoPersonagem:
	var e := EdicaoPersonagem.new()
	e.ficha = {"id": "actor." + Criacoes.novo_id("personagem"), "name": nome, "text": "", "hp": 100, "speed_mps": 5, "armor": 0, "armor_max": 100,
		"weapons": ["weapon.espada"], "spells": ["spell.orbe", "spell.egide", "spell.pulso"], "model": "cavaleiro", "colors": {}, "profile": "profile.agressivo", "sheet": "equilibrada"}
	e.doc = Criacoes.nova("personagem", nome, e.ficha)
	return e


static func de_doc(d: Dictionary) -> EdicaoPersonagem:
	var e := EdicaoPersonagem.new()
	e.doc = d
	for a in d.actors:
		if a.id == d.creation.target:
			e.ficha = a
	return e


static func pontos(a: Dictionary, regras: Dictionary) -> float:
	var p: Dictionary = regras.per_point
	return (a.hp - 100.0) / p.hp + (a.speed_mps - 5.0) / p.speed_mps + a.armor / p.armor


static func problemas(a: Dictionary, regras: Dictionary) -> PackedStringArray:
	var e := PackedStringArray()
	if a.get("sheet", "") != "equilibrada":
		return e
	for k in LIVRE:
		if a[k] < regras[k][0] - 0.0001 or a[k] > regras[k][1] + 0.0001:
			e.append("%s.%s: fora da ficha equilibrada (%s a %s)" % [a.id, k, regras[k][0], regras[k][1]])
	if pontos(a, regras) > regras.points + 0.0001:
		e.append("%s: a ficha passou %.1f pontos do limite equilibrado" % [a.id, pontos(a, regras) - regras.points])
	return e


func erros_ficha() -> PackedStringArray:
	return problemas(ficha, doc.character_rules)


func faixa(campo: String) -> Array:
	return LIVRE[campo] if ficha.sheet == "livre" else doc.character_rules[campo]


func definir(campo: String, v: float) -> void:
	var f := faixa(campo)
	ficha[campo] = snappedf(clampf(v, f[0], f[1]), 0.01)
	if campo == "armor":
		ficha.armor_max = maxf(100.0, ficha.armor)
	salvo = false


func ficha_livre(sim: bool) -> void:
	ficha.sheet = "livre" if sim else "equilibrada"
	for c in CAMPOS:
		definir(c[0], ficha[c[0]])


func cor(parte: String, c: String) -> void:
	if c == "":
		ficha.colors.erase(parte)
	else:
		ficha.colors[parte] = "#" + c
	salvo = false


## Põe ou tira uma arma ou magia, respeitando o máximo de espaços.
func alternar(campo: String, id: String, maximo: int) -> void:
	var l: Array = ficha[campo]
	if l.has(id):
		l.erase(id)
	else:
		if l.size() >= maximo:
			l.pop_front()
		l.append(id)
	salvo = false


func renomear(nome: String) -> void:
	if nome.strip_edges() != "":
		ficha.name = nome.strip_edges()
		doc.creation.name = ficha.name
		salvo = false


func salvar() -> PackedStringArray:
	var e := Criacoes.salvar(doc)
	salvo = e.is_empty()
	return e
