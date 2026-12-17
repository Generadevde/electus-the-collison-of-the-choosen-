class_name Ajudantes
extends Node3D
## O que a magia deixa lutando por alguém: criaturas, torretas e torres de bônus. Também os bônus das passivas e as magias automáticas.
## Não são participantes: não contam para a vitória. Têm vida, apanham de tudo e somem com o tempo ou com o dono.

const PESO := 0.6        ## força do elemento nos golpes das criaturas: metade dos efeitos de uma magia inteira
const ALTURA_TIRO := 1.3

var campo: CampoMagico
var lista: Array = []    ## {c, m, op, pos, frente, raio, alto, hp, hp_max, dano, resta, relogio, alvo, no, corpo, vez}
var _conta := 0


func limpar() -> void:
	for a in lista:
		_tirar(a)
	lista.clear()


func _tirar(a: Dictionary) -> void:
	if a.corpo:
		a.corpo.queue_free()
	if a.no and is_instance_valid(a.no):
		AjudanteVisual.encerrar(a.no)


func de(c: Combatente, op: String) -> Array:
	return lista.filter(func(a): return a.c == c and a.op == op)


func erguer(c: Combatente, m: Dictionary) -> void:
	var op: String = m.operation
	var b: Dictionary = m[op]
	var t := Magia.toque(m, "dividir")
	var n := 1 if t.is_empty() else int(t.count)
	var meus := de(c, op)
	while not meus.is_empty() and meus.size() + n > int(b["max"]) * n:
		var velho: Dictionary = meus.pop_front()
		lista.erase(velho)
		_tirar(velho)
	var centro := c.global_position + c.frente * 1.8
	if b.has("place_m"):
		centro = campo.mirar_chao(c, b.place_m)
		if Regras.distancia_h(centro, c.global_position) < 1.5:
			centro = c.global_position + c.frente * 1.8
	for k in n:
		var pos := centro
		if n > 1:
			pos += c.frente.rotated(Vector3.UP, TAU * k / n) * 1.1
		# Não nasce do outro lado de uma parede.
		var bate := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.torso(), pos + Vector3.UP * 0.9, 1))
		if bate:
			pos = bate.position + (c.torso() - bate.position).normalized() * 0.5
		pos = campo.no_chao(pos)
		var tam: float = 1.0 if t.is_empty() else t.size_factor
		var hp: float = maxf(roundf(b.hp * tam), 1.0)
		var a := {"c": c, "m": m, "op": op, "pos": pos, "frente": c.frente, "hp": hp, "hp_max": hp, "resta": b.duration_s, "relogio": 0.5, "alvo": null, "vez": k,
			"dano": maxf(roundf(b.get("damage", 0.0) * (1.0 if t.is_empty() else t.factor)), 1.0), "corpo": null, "tam": tam,
			"raio": {"summon": 0.45, "turret": 0.45, "totem": 0.4}[op] * tam, "alto": {"summon": 1.8, "turret": 1.7, "totem": 2.6}[op] * tam}
		if op != "summon":
			a.corpo = _solido(pos, a.raio, a.alto)
		a.no = AjudanteVisual.criar(self, a, campo.resolver)
		lista.append(a)


## Barra gente, mas não tiros nem a visão.
func _solido(pos: Vector3, raio: float, alto: float) -> StaticBody3D:
	var s := StaticBody3D.new()
	s.collision_layer = 2
	s.collision_mask = 0
	var f := CollisionShape3D.new()
	var ci := CylinderShape3D.new()
	ci.radius = raio
	ci.height = alto
	f.shape = ci
	f.position.y = alto / 2.0
	s.add_child(f)
	s.position = pos
	add_child(s)
	return s


func passo(delta: float, gente: Array[Combatente]) -> Array:
	var r := []
	for a in lista.duplicate():
		a.resta -= delta
		a.relogio -= delta
		if a.resta <= 0.0 or a.hp <= 0.0 or not a.c.estado.vivo():
			lista.erase(a)
			_tirar(a)
			if a.hp <= 0.0:
				MagiaVisual.impacto(self, a.pos + Vector3.UP * 0.8, 1.0, a.m)
			if a.op != "totem":
				campo._fim(a.c, a.m, a.pos, a.dano * 2.0)
			continue
		match a.op:
			"turret":
				_passo_torreta(a, gente)
			"summon":
				r.append_array(_passo_criatura(a, delta, gente))
		AjudanteVisual.mover(a, delta)
	return r


func _ver(de_onde: Vector3, b: Combatente) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de_onde, b.torso(), 1)).is_empty()


func _mais_perto(a: Dictionary, gente: Array[Combatente], alcance: float) -> Combatente:
	var perto: Combatente
	var longe := alcance
	for b in gente:
		if b == a.c or not b.estado.vivo() or b.estado.planando or not a.c.estado.pode_atingir(b.estado):
			continue
		var d := Regras.distancia_h(b.global_position, a.pos)
		if d < longe and _ver(a.pos + Vector3.UP * ALTURA_TIRO * a.tam, b):
			longe = d
			perto = b
	return perto


func _passo_torreta(a: Dictionary, gente: Array[Combatente]) -> void:
	if a.relogio > 0.0:
		return
	var b: Dictionary = a.m.turret
	a.alvo = _mais_perto(a, gente, b.reach_m)
	if a.alvo == null:
		a.relogio = 0.2
		return
	a.relogio = b.tick_s
	var sai: Vector3 = a.pos + Vector3.UP * ALTURA_TIRO * a.tam
	var ate: Vector3 = a.alvo.torso() + Regras.horizontal(a.alvo.velocity) * sai.distance_to(a.alvo.torso()) / b.speed_mps * 0.6
	var dir := (ate - sai).normalized()
	a.frente = Regras.horizontal(dir).normalized()
	if not a.has("tiro"):
		var bloco := {"damage": a.dano, "speed_mps": b.speed_mps, "radius_m": b.radius_m, "gravity": 0.0, "reach_m": b.reach_m + 6.0, "splash_m": b.splash_m, "splash_factor": b.splash_factor}
		var mg: Dictionary = a.m.duplicate(true)
		mg.operation = "projectile"
		mg.projectile = bloco
		a.tiro = {"id": a.m.id, "model": "cajado", "color": a.m.color, "damage": a.dano, "reach_m": bloco.reach_m, "projectile": bloco, "name": a.m.name, "magia": mg, "vfx": [], "peso": PESO}
	campo.resolver.lancar(a.c, a.tiro, sai + a.frente * 0.5, dir)
	AjudanteVisual.atirou(a)


func _passo_criatura(a: Dictionary, delta: float, gente: Array[Combatente]) -> Array:
	var b: Dictionary = a.m.summon
	_conta += 1
	if a.alvo != null and (not is_instance_valid(a.alvo) or not a.alvo.estado.vivo()):
		a.alvo = null
	if (_conta + a.vez) % 15 == 0:
		a.alvo = _mais_perto(a, gente, b.reach_m)
	var ate: Vector3
	var folga: float
	if a.alvo:
		ate = a.alvo.global_position
		folga = b.hit_m * 0.8
	else:
		ate = a.c.global_position - a.c.frente.rotated(Vector3.UP, 0.9 * (a.vez - 0.5)) * 2.2
		folga = 0.6
		if Regras.distancia_h(a.pos, a.c.global_position) > b.reach_m * 1.2 or absf(a.pos.y - a.c.global_position.y) > 3.0 and Regras.distancia_h(a.pos, a.c.global_position) < 4.0:
			a.pos = campo.no_chao(a.c.global_position - a.c.frente * 1.2)  # ficou para trás
	var d := Regras.horizontal(ate - a.pos)
	a.andando = d.length() > folga and a.relogio < b.tick_s - 0.35
	if d.length() > 0.1:
		a.frente = (a.frente as Vector3).slerp(d.normalized(), minf(delta * 10.0, 1.0)).normalized() if a.frente.dot(d.normalized()) > -0.95 else d.normalized()
	if a.andando:
		_andar(a, d.normalized(), b.speed_mps * delta)
	if a.alvo == null or a.relogio > 0.0 or d.length() > b.hit_m + a.alvo.estado.raio or absf(a.alvo.global_position.y - a.pos.y) > 2.0:
		return []
	a.relogio = b.tick_s
	AjudanteVisual.bateu(a)
	return campo._ferir(a.c, a.m, a.alvo, a.dano, a.pos, gente, PESO)


## Passo simples: encosta em parede, escorrega por ela; degrau alto, não sobe.
func _andar(a: Dictionary, dir: Vector3, quanto: float) -> void:
	for outro in lista:
		if outro != a and outro.op == "summon" and Regras.distancia_h(outro.pos, a.pos) < 0.9:
			dir += Regras.horizontal(a.pos - outro.pos).normalized() * 0.6
	var peito: Vector3 = a.pos + Vector3.UP * 0.8
	var espaco := get_world_3d().direct_space_state
	var bate := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(peito, peito + dir.normalized() * 0.8, 1))
	if bate:
		var lado := Regras.horizontal(dir.slide(bate.normal))
		if lado.length() < 0.2:
			lado = Regras.horizontal(bate.normal).cross(Vector3.UP) * (1.0 if a.vez % 2 == 0 else -1.0)
		dir = lado
		if dir.length() < 0.05 or not espaco.intersect_ray(PhysicsRayQueryParameters3D.create(peito, peito + dir.normalized() * 0.6, 1)).is_empty():
			return
	var novo := campo.no_chao(a.pos + dir.normalized() * quanto)
	if absf(novo.y - a.pos.y) < 1.2:
		a.pos = novo


# --- Apanhar ---

func _inimigo(a: Dictionary, por: Combatente) -> bool:
	return por != a.c and por.estado.pode_atingir(a.c.estado)


func ferir(a: Dictionary, dano: float) -> void:
	a.hp -= dano
	Efeitos.faisca_parede(self, a.pos + Vector3.UP * a.alto * 0.6)


## Primeiro ajudante inimigo no caminho de um tiro: {a, t}, ou vazio.
func no_trecho(por: Combatente, de_onde: Vector3, ate: Vector3, raio: float) -> Dictionary:
	var r := {}
	for a in lista:
		if _inimigo(a, por):
			var t := Regras.trecho_atinge(de_onde, ate, a.pos, a.raio + raio, a.alto)
			if t >= 0.0 and t < r.get("t", 2.0):
				r = {"a": a, "t": t}
	return r


func em_volta(por: Combatente, pos: Vector3, raio: float, dano: float) -> void:
	for a in lista:
		if _inimigo(a, por) and Regras.distancia_h(a.pos, pos) <= raio + a.raio and absf(a.pos.y - pos.y) < 2.6:
			ferir(a, dano)


func no_cone(c: Combatente, alcance: float, arco: float, dano: float) -> void:
	for a in lista:
		if _inimigo(a, c) and Regras.no_alcance(c.global_position, c.frente, a.pos, alcance + a.raio, arco) and absf(a.pos.y - c.global_position.y) < 2.2:
			ferir(a, dano)


## Golpe corpo a corpo: uma vez por golpe.
func bater(c: Combatente) -> void:
	var e := c.estado
	for a in lista:
		var k := "golpe_%d" % e.uid
		if _inimigo(a, c) and a.get(k, -1) != e.golpes and Regras.no_alcance(c.global_position, e.dir_golpe, a.pos, e.arma_atual().reach_m + a.raio, e.arma_atual().arc_deg) and absf(a.pos.y - c.global_position.y) < 2.2:
			a[k] = e.golpes
			ferir(a, roundf(e.arma_atual().damage * (1.0 + e.bonus.get("damage_pct", 0.0) / 100.0)))


## Ajudante inimigo ao alcance, para os bots.
func perto_de(c: Combatente, alcance: float) -> Dictionary:
	for a in lista:
		if _inimigo(a, c) and Regras.distancia_h(a.pos, c.global_position) < alcance + a.raio and absf(a.pos.y - c.global_position.y) < 2.0:
			return a
	return {}


# --- Bônus das passivas e das torres ---

## Recalcula os bônus de todos. Do mesmo elemento vale só o mais forte; elementos diferentes somam.
func dar_bonus(gente: Array[Combatente]) -> void:
	for c in gente:
		var por_el := {}
		for k in c.estado.magias.size():
			var m: Dictionary = c.estado.magias[k]
			if c.estado.ligadas[k]:
				por_el[m.recipe.element] = maxf(por_el.get(m.recipe.element, 0.0), m.passive.strength)
		for a in lista:
			if a.op == "totem" and (a.c == c or a.c.estado.equipe >= 0 and a.c.estado.equipe == c.estado.equipe) and Regras.distancia_h(a.pos, c.global_position) <= a.m.totem.radius_m and absf(a.pos.y - c.global_position.y) < 3.0:
				por_el[a.m.recipe.element] = maxf(por_el.get(a.m.recipe.element, 0.0), a.m.totem.strength)
		var b := {}
		Habilidades.fixos(c.estado, b)
		if por_el.is_empty():
			if not c.estado.bonus.is_empty() or not b.is_empty():
				c.estado.bonus = b
			continue
		for el in por_el:
			var x := Magia.achar(Magia._vigentes(), "elements", el)
			for k in x.boon:
				b[k] = x.boon[k] if k.ends_with("_s") else b.get(k, 0.0) + x.boon[k] * por_el[el]
			b.cor = x.color
		c.estado.bonus = b


## Dano a mais de quem bate, a menos de quem apanha, e vida roubada.
func pesar(impactos: Array, gente: Array[Combatente]) -> void:
	for i in impactos:
		if i.atacante < 0 or i.dano <= 0:
			continue
		var quem := gente[i.atacante].estado
		var alvo := gente[i.alvo].estado
		if quem.bonus.is_empty() and alvo.bonus.is_empty():
			continue
		i.dano = maxi(roundi(i.dano * (1.0 + quem.bonus.get("damage_pct", 0.0) / 100.0) * (1.0 - minf(alvo.bonus.get("resist_pct", 0.0), 60.0) / 100.0)), 1)
		if i.atacante != i.alvo and quem.vivo():
			quem.roubar(i.dano * quem.bonus.get("steal_pct", 0.0) / 100.0)


# --- Magias automáticas ---

## Índice da magia que deve sair sozinha agora, ou -1. Vale para o jogador e para os bots.
func automatica(c: Combatente, gente: Array[Combatente]) -> int:
	var e := c.estado
	if e.magias.is_empty() or c.controlador == null or not c.controles_ativos or not e.vivo() or e.planando or e.congelado_s > 0.0 or e.canal_s > 0.0 or e.avanco_s > 0.0 or e.fase in [EstadoCombate.Fase.CONJURA, EstadoCombate.Fase.USO]:
		return -1
	for i in e.magias.size():
		var m: Dictionary = e.magias[i]
		if e.recargas[i] > 0.0 or e.energia < m.cost or Magia.toque(m, "automatica").is_empty():
			continue
		var b: Dictionary = m[m.operation]
		if m.operation in ["summon", "turret", "totem"] and not de(c, m.operation).is_empty():
			continue
		if m.operation == "shield" and e.escudo > 0:
			continue
		var alcance: float = {"projectile": 20.0, "pulse": b.get("radius_m", 0.0) * 0.9, "shield": 8.0, "summon": 16.0, "totem": 14.0}.get(m.operation, b.get("reach_m", 10.0) * 0.9)
		var arco: float = {"projectile": 80.0, "cone": b.get("arc_deg", 60.0) * 0.8}.get(m.operation, 360.0)
		var alvo: Combatente
		for x in gente:
			if x != c and x.estado.vivo() and not x.estado.planando and e.pode_atingir(x.estado) and Regras.no_alcance(c.global_position, c.frente, x.global_position, alcance, arco) and absf(x.global_position.y - c.global_position.y) < (2.2 if m.operation in ["cone", "pulse"] else 12.0) and CombatResolver.tem_visao(c, x):
				alcance = Regras.distancia_h(c.global_position, x.global_position)
				alvo = x
		if alvo:
			c.intencao.mira = alvo.torso()
			return i
	return -1
