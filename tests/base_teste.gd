class_name BaseTeste
extends RefCounted
## Base dos testes: verificações e montagem rápida de participantes sem cena.

var falhas: PackedStringArray = []
var verificacoes := 0
var arvore: SceneTree
const DT := 1.0 / 60.0


func igual(obtido: Variant, esperado: Variant, msg: String) -> void:
	verificacoes += 1
	if obtido != esperado:
		falhas.append("%s: esperado %s, obtido %s" % [msg, str(esperado), str(obtido)])


func certo(cond: bool, msg: String) -> void:
	verificacoes += 1
	if not cond:
		falhas.append(msg)


func perto(obtido: float, esperado: float, folga: float, msg: String) -> void:
	certo(absf(obtido - esperado) <= folga, "%s: esperado %s ± %s, obtido %s" % [msg, esperado, folga, obtido])


func catalogo() -> Catalogo:
	return Catalogo.carregar()


func participante(pos: Vector3, frente: Vector3, espaco := 0) -> Dictionary:
	var c := catalogo()
	var e := EstadoCombate.new(c.ator("actor.duelista"), c)
	e.espaco = espaco
	return {"estado": e, "pos": pos, "frente": frente}


static func ve_tudo(_a, _b, _i, _j) -> bool:
	return true


static func ve_nada(_a, _b, _i, _j) -> bool:
	return false


## Um passo puro: intenções (índice -> Intencao), tempos, impactos, mortes. Devolve {impactos, caidos}.
func passo(ps: Array, intencoes := {}, visao: Callable = ve_tudo) -> Dictionary:
	for i in ps.size():
		ps[i].estado.aplicar(intencoes.get(i, Intencao.new()), ps[i].frente)
	for p in ps:
		p.estado.avancar(DT)
	var imps := Regras.impactos_do_passo(ps, visao, ps[0].estado.combate)
	return {"impactos": imps, "caidos": Regras.aplicar_impactos(ps, imps)}


## Executa um golpe completo do índice `i` e devolve os impactos.
func golpe(ps: Array, i := 0, visao: Callable = ve_tudo, guardas := []) -> Array:
	var total := []
	for n in 200:
		var ints := {}
		for g in guardas:
			var ig := Intencao.new()
			ig.guardar = true
			ints[g] = ig
		if n == 0:
			var ia := Intencao.new()
			ia.atacar = true
			ints[i] = ia
		total.append_array(passo(ps, ints, visao).impactos)
		if n > 0 and not ps[i].estado.em_golpe():
			break
	return total


func intencao(campos: Dictionary) -> Intencao:
	var i := Intencao.new()
	for k in campos:
		i.set(k, campos[k])
	return i


func esperar_fisica(n: int) -> void:
	for i in n:
		await arvore.physics_frame
