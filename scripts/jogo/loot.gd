class_name Loot
extends Node3D
## Itens no chão. Cada item tem um uid e existe em um só lugar: no chão ou num espaço de alguém.

const ALCANCE_VER := 25.0

var catalogo: Catalogo
var itens: Dictionary = {}   ## uid -> {uid, ref, qtd, pos, no}
var criados := {}            ## ref -> quantidade criada na partida (para conferir duplicação)
var permitidos: Array = []    ## tipos aceitos nesta partida; vazio = todos
var some_inicial := false    ## com retorno, a arma inicial de quem cai não fica no chão
var tema: Tema
var _prox := 1


func limpar() -> void:
	for c in get_children():
		c.queue_free()
	itens.clear()
	criados.clear()


## Sorteia um item por ponto, sempre igual para a mesma semente.
func distribuir(mapa: Dictionary, rng: RandomNumberGenerator) -> void:
	var relevo: Relevo = Relevo.de_dados(mapa.terrain) if mapa.has("terrain") else null
	for p in mapa.loot_points:
		var e := sortear(_filtrar(tema.tabela(p.table) if tema else catalogo.item(p.table)), rng)
		if e.is_empty():
			continue
		criar(e.ref, int(e.qty), Vector3(p.pos_xz[0], (relevo.altura(Vector2(p.pos_xz[0], p.pos_xz[1])) if relevo else 0.0) + p.get("y_m", 0.0), p.pos_xz[1]))


static func tipo(reg: Dictionary) -> String:
	if reg.has("kind"):
		return "distancia" if reg.kind == "projectile" else "corpo"
	return "cura" if reg.effect == "heal" else "protecao"


func _filtrar(tabela: Dictionary) -> Dictionary:
	if permitidos.is_empty():
		return tabela
	return {"entries": tabela.entries.filter(func(e): return permitidos.has(tipo(catalogo.item(e.ref))))}


static func sortear(tabela: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if tabela.entries.is_empty():
		return {}
	var total := 0.0
	for e in tabela.entries:
		total += e.weight
	var x := rng.randf() * total
	for e in tabela.entries:
		x -= e.weight
		if x <= 0.0:
			return e
	return tabela.entries[-1]


func criar(ref: String, qtd: int, pos: Vector3) -> int:
	criados[ref] = criados.get(ref, 0) + qtd
	var uid := _prox
	_prox += 1
	_por_no_chao(uid, ref, qtd, pos)
	return uid


func _por_no_chao(uid: int, ref: String, qtd: int, pos: Vector3) -> void:
	var no := ItemChao.new()
	no.montar(catalogo.item(ref))
	no.position = pos
	add_child(no)
	itens[uid] = {"uid": uid, "ref": ref, "qtd": qtd, "pos": pos, "no": no}


func _tirar_do_chao(uid: int) -> Dictionary:
	var it: Dictionary = itens[uid]
	itens.erase(uid)
	it.no.queue_free()
	return it


## Item mais próximo ao alcance da mão, ou {}.
func mais_proximo(c: Combatente) -> Dictionary:
	var melhor := {}
	var d: float = c.estado.combate.pickup_m
	for it in itens.values():
		var x := Regras.distancia_h(c.global_position, it.pos)
		if x < d and absf(c.global_position.y - it.pos.y) < c.estado.combate.pickup_height_m:  # não alcança o andar de cima
			d = x
			melhor = it
	return melhor


func apanhar(c: Combatente) -> bool:
	if not c.estado.livre():
		return false
	var it := mais_proximo(c)
	if it.is_empty():
		return false
	var ok := _apanhar_arma(c, it) if it.ref.begins_with("weapon.") else _apanhar_util(c, it)
	if ok:
		c.ao_apanhar()
	return ok


func _apanhar_arma(c: Combatente, it: Dictionary) -> bool:
	var e := c.estado
	var i := e.espaco
	if not e.armas[i].is_empty():
		var outro := 1 - i
		if e.armas[outro].is_empty():
			i = outro
		else:
			_largar_arma(c, i)  # troca rápida: a arma ativa vai para o chão
	_tirar_do_chao(it.uid)
	e.armas[i] = catalogo.arma(it.ref)
	e.armas_uid[i] = it.uid
	e.espaco = i
	return true


func _apanhar_util(c: Combatente, it: Dictionary) -> bool:
	var e := c.estado
	var reg := catalogo.item(it.ref)
	for u in e.utils:
		if not u.is_empty() and u.ref == it.ref and u.qtd < reg.max_stack:
			var cabe: int = mini(int(reg.max_stack) - u.qtd, it.qtd)
			u.qtd += cabe
			it.qtd -= cabe
			if it.qtd <= 0:
				_tirar_do_chao(it.uid)
			return true
	for i in e.utils.size():
		if e.utils[i].is_empty():
			_tirar_do_chao(it.uid)
			e.utils[i] = {"uid": it.uid, "ref": it.ref, "qtd": it.qtd, "reg": reg}
			return true
	return false


func descartar_arma(c: Combatente) -> bool:
	if not c.estado.livre() or c.estado.armas[c.estado.espaco].is_empty():
		return false
	_largar_arma(c, c.estado.espaco)
	return true


func _largar_arma(c: Combatente, i: int) -> void:
	var e := c.estado
	var uid: int = e.armas_uid[i]
	var ref: String = e.armas[i].id
	e.armas[i] = {}
	e.armas_uid[i] = 0
	if uid == 0:  # arma inicial: passa a existir como item agora
		criar(ref, 1, _perto(c, i))
	else:
		_por_no_chao(uid, ref, 1, _perto(c, i))


## Ao cair, tudo volta ao chão.
func largar_tudo(c: Combatente) -> void:
	var e := c.estado
	for i in 2:
		if not e.armas[i].is_empty():
			if some_inicial and e.armas_uid[i] == 0:
				e.armas[i] = {}
			else:
				_largar_arma(c, i)
		if not e.utils[i].is_empty():
			var u: Dictionary = e.utils[i]
			e.utils[i] = {}
			_por_no_chao(u.uid, u.ref, u.qtd, _perto(c, i + 2))


func _perto(c: Combatente, i: int) -> Vector3:
	var p := c.global_position + Vector3(cos(i * 1.9 + 0.5), 0, sin(i * 1.9 + 0.5)) * 0.9
	var q := PhysicsRayQueryParameters3D.create(c.torso(), p + Vector3.UP * 0.6, 1)
	if not c.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		p = c.global_position
	return Vector3(p.x, c.global_position.y, p.z)


## Confere se nada duplicou nem sumiu: criados = chão + mãos + gastos. Devolve os problemas.
func auditar(participantes: Array) -> PackedStringArray:
	var problemas := PackedStringArray()
	var uids := {}
	var total := {}
	var contar := func(uid: int, ref: String, qtd: int):
		if uids.has(uid):
			problemas.append("uid %d repetido (%s)" % [uid, ref])
		uids[uid] = true
		total[ref] = total.get(ref, 0) + qtd
	for it in itens.values():
		contar.call(it.uid, it.ref, it.qtd)
	for c in participantes:
		for i in 2:
			if c.estado.armas_uid[i] != 0:
				contar.call(c.estado.armas_uid[i], c.estado.armas[i].id, 1)
			if not c.estado.utils[i].is_empty():
				var u: Dictionary = c.estado.utils[i]
				contar.call(u.uid, u.ref, u.qtd)
	var gastos := 0
	for c in participantes:
		gastos += c.estado.usados
	var falta := 0
	for ref in criados:
		var dif: int = criados[ref] - total.get(ref, 0)
		if ref.begins_with("weapon.") and dif != 0:
			problemas.append("%s: criadas %d, existem %d" % [ref, criados[ref], total.get(ref, 0)])
		elif ref.begins_with("item."):
			if dif < 0:
				problemas.append("%s duplicado" % ref)
			falta += dif
	if falta != gastos:
		problemas.append("utilitários: faltam %d, gastos %d" % [falta, gastos])
	return problemas
