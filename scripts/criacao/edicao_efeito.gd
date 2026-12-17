class_name EdicaoEfeito
extends RefCounted
## Efeito visual em edição: base, cor, tamanho e duração. Não tem nenhum número de combate.

const BASES := [["Projétil", "projetil"], ["Impacto", "impacto"], ["Área", "area"], ["Aura", "aura"]]

var doc: Dictionary
var fx: Dictionary
var salvo := true


static func novo(nome: String) -> EdicaoEfeito:
	var e := EdicaoEfeito.new()
	e.fx = {"id": "vfx." + Criacoes.novo_id("efeito"), "name": nome, "base": "impacto", "color": "#ff9a2e", "size": 1.0, "duration": 1.0}
	e.doc = Criacoes.nova("efeito", nome, e.fx)
	return e


static func de_doc(d: Dictionary) -> EdicaoEfeito:
	var e := EdicaoEfeito.new()
	e.doc = d
	for v in d.vfx:
		if v.id == d.creation.target:
			e.fx = v
	return e


func definir(campo: String, v: Variant) -> void:
	fx[campo] = v
	salvo = false


func renomear(nome: String) -> void:
	if nome.strip_edges() != "":
		definir("name", nome.strip_edges())
		doc.creation.name = fx.name


func salvar() -> PackedStringArray:
	var e := Criacoes.salvar(doc)
	salvo = e.is_empty()
	return e
