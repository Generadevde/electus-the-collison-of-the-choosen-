class_name CampoMagico
extends Node3D
## Magias que continuam no mundo: áreas no chão, paredes, segundas explosões e avanços. Também o efeito natural de cada elemento.
## Quem chama é o CombatResolver, uma vez por passo; tudo aqui devolve impactos, que seguem o caminho dos golpes.

const PESO_TIQUE := 0.34      ## quanto cada tique de área conta para congelar ou prender

var resolver: CombatResolver
var zonas: Array = []         ## {c, m, pos, raio, dano, resta, tique, no}
var paredes: Array = []       ## {c, m, pontos, dir, resta, tique, hp, solida, corpos, no}
var estouros: Array = []      ## {c, m, pos, raio, dano, em}
var feixes: Array = []        ## {c, m, resta, tique, no, ate}
var armadilhas: Array = []    ## {c, m, pos, dano, raio, arma, resta, no}
var avancos: Array = []       ## {c, m, feridos, resta, no}


var ajudas := Ajudantes.new()


func _ready() -> void:
	ajudas.campo = self
	add_child(ajudas)


func limpar() -> void:
	ajudas.limpar()
	for x in zonas + paredes + avancos + feixes + armadilhas:
		_soltar(x)
	for a in avancos:
		if is_instance_valid(a.c):
			a.c.collision_mask = 3
	zonas.clear()
	paredes.clear()
	estouros.clear()
	feixes.clear()
	armadilhas.clear()
	avancos.clear()


func _soltar(x: Dictionary) -> void:
	for b in x.get("corpos", []):
		b.queue_free()
	if x.get("no") and is_instance_valid(x.no):
		MagiaVisual.encerrar(x.no)


func _chuva() -> float:
	return resolver.clima.atual.rain if resolver.clima else 0.0


# --- Efeito do elemento ---

## Aplica o elemento em quem foi atingido. `peso` < 1: tique de área. Guarda segura o efeito.
func tocar_elemento(c: Combatente, m: Dictionary, b: Combatente, dano: float, guardado: bool, lista: Array[Combatente], peso := 1.0, centro := Vector3.INF) -> Array:
	var el := Magia.elemento(m)
	if el.get("params", {}).has("guard_break") and peso >= 1.0:
		b.estado.abalar()
	if el.is_empty() or guardado or not b.estado.vivo():
		return []
	var p: Dictionary = el.params
	var durar: float = Magia.toque(m, "durar").get("factor", 1.0) if not m[m.operation].has("duration_s") else 1.0
	var r := []
	if p.has("burn_s"):
		b.estado.queimar(p.burn_dps, p.burn_s * durar * (1.0 - _chuva() * p.rain_loss), c, m.id)
		if p.has("burn_spread_m") and peso >= 0.5:  # incêndio: passa para quem está colado no alvo
			for x in lista:
				if x != b and x != c and x.estado.vivo() and c.estado.pode_atingir(x.estado) and x.torso().distance_to(b.torso()) < p.burn_spread_m:
					x.estado.queimar(p.burn_dps, p.burn_s * 0.6 * (1.0 - _chuva() * p.rain_loss), c, m.id)
	var para := Magia.toque(m, "paralisar")
	if not para.is_empty() and peso >= 0.5:
		b.estado.paralisar(para.stun_s, para.immune_s, "" if p.has("slow_pct") else m.color)
	if p.has("slow_pct"):
		b.estado.esfriar(p.slow_pct, p.slow_s * durar, p.freeze_s, p.immune_s, peso)
	if p.has("root_s"):
		b.estado.prender(p.root_s * durar, p.immune_s, peso)
	if p.has("push_m"):
		if not p.has("burn_s"):
			b.estado.queima_s = 0.0
		if centro != Vector3.INF:  # área: suga para o meio
			var meio := Regras.horizontal(centro - b.global_position)
			if meio.length() > 0.4:
				b.estado.empurrar(meio, minf(p.pull_m, meio.length()), false)
		elif peso > 0.5 and m.operation != "pulse":
			var de := Regras.horizontal(b.global_position - c.global_position)
			b.estado.empurrar(de if de.length() > 0.1 else c.frente, p.push_m * peso, peso >= 1.0)
	if p.has("shield_factor"):
		c.estado.receber_escudo(mini(c.estado.escudo + ceili(dano * p.shield_factor), int(p.shield_cap)), p.shield_s, m.color)
		b.estado.revelado_s = maxf(b.estado.revelado_s, p.reveal_s * durar)
	if p.has("steal_factor"):
		if c.estado.vivo() and c.estado.vida < c.estado.vida_max:
			c.estado.curar(ceilf(dano * p.steal_factor))
			MagiaVisual.dreno(self, b.torso(), c.torso(), Color(m.color))
		b.estado.cegar(p.blind_s * durar, p.blind_factor)
	if p.has("jump_m") and peso > 0.5:
		var longe: float = p.jump_m * durar * (1.0 + _chuva() * p.rain_jump)
		var alvo: Combatente
		for x in lista:
			if x != b and x != c and x.estado.vivo() and c.estado.pode_atingir(x.estado) and x.torso().distance_to(b.torso()) < longe and CombatResolver.tem_visao(b, x):
				longe = x.torso().distance_to(b.torso())
				alvo = x
		if alvo:
			MagiaVisual.salto(self, b.torso(), alvo.torso(), Color(m.color))
			r.append({"atacante": lista.find(c), "alvo": lista.find(alvo), "guardado": false, "arma": m.id, "dano": maxi(roundi(dano * p.jump_factor), 1)})
	return r


func _ferir(c: Combatente, m: Dictionary, b: Combatente, dano: float, de: Vector3, lista: Array[Combatente], peso := 1.0, centro := Vector3.INF) -> Array:
	if dano <= 0.0:
		return []
	var g: bool = peso >= 0.5 and not Magia.elemento(m).get("params", {}).has("guard_break") and Regras.esta_guardado(b.estado, b.global_position, b.frente, de)
	var r := [{"atacante": lista.find(c), "alvo": lista.find(b), "guardado": g, "arma": m.id, "leve": peso < 0.5, "dano": Regras.dano_final(dano, g, b.estado.guarda().damage_factor)}]
	r.append_array(tocar_elemento(c, m, b, dano, g, lista, peso, centro))
	return r


## Natureza cura quem lançou e os aliados dentro da área.
func _curar_em(c: Combatente, m: Dictionary, dano: float, onde: Vector3, raio: float, lista: Array[Combatente]) -> void:
	var f: float = Magia.elemento(m).get("params", {}).get("heal_factor", 0.0)
	if f <= 0.0:
		return
	for b in lista:
		var meu: bool = b == c or (c.estado.equipe >= 0 and b.estado.equipe == c.estado.equipe)
		if meu and b.estado.vivo() and b.estado.vida < b.estado.vida_max and Regras.distancia_h(b.global_position, onde) <= raio and absf(b.global_position.y - onde.y) < 2.6:
			b.estado.curar(ceilf(dano * f))
			Efeitos.cura(b, true)


func _alvos(c: Combatente, lista: Array[Combatente]) -> Array:
	return lista.filter(func(b): return b != c and b.estado.vivo() and c.estado.pode_atingir(b.estado))


func fator_madeira(m: Dictionary) -> float:
	return Magia.elemento(m).get("params", {}).get("wood_factor", 1.0)


# --- Conjurar ---

func conjurar(c: Combatente, m: Dictionary, lista: Array[Combatente]) -> Array:
	var b: Dictionary = m[m.operation]
	var r := []
	match m.operation:
		"summon", "turret", "totem":
			ajudas.erguer(c, m)
		"cone":
			ajudas.no_cone(c, b.reach_m, b.arc_deg, b.damage)
			for x in _alvos(c, lista):
				if absf(x.global_position.y - c.global_position.y) < resolver.altura_golpe() and Regras.no_alcance(c.global_position, c.frente, x.global_position, b.reach_m + x.estado.raio, b.arc_deg) and CombatResolver.tem_visao(c, x):
					var vem := _ferir(c, m, x, b.damage, c.global_position, lista)
					if b.push_m > 0.0:
						x.estado.empurrar(x.global_position - c.global_position, b.push_m * (0.5 if vem[0].guardado else 1.0), not vem[0].guardado)
					r.append_array(vem)
			_curar_em(c, m, b.damage, c.global_position, 1.0, lista)
			_ferir_objetos_cone(c, m, b)
			MagiaVisual.cone(self, c.torso() + c.frente * 0.5, c.frente, b.reach_m, b.arc_deg, m)
			_marcar_estouro(c, m, c.global_position + c.frente * b.reach_m * 0.6, b.damage)
			_apagar_fogo(c, m, c.global_position + c.frente * b.reach_m * 0.5, b.reach_m * 0.5)
		"pulse":
			ajudas.em_volta(c, c.global_position, b.radius_m, b.damage)
			_curar_em(c, m, b.damage, c.global_position, b.radius_m, lista)
			_marcar_estouro(c, m, c.global_position, b.damage, b.radius_m)
			_apagar_fogo(c, m, c.global_position, b.radius_m)
		"zone":
			var centro := mirar_chao(c, b.reach_m)
			_apagar_fogo(c, m, centro, b.radius_m)
			var t := Magia.toque(m, "dividir")
			if t.is_empty():
				_criar_zona(c, m, centro, b.radius_m, b.damage)
			else:
				var frente := Regras.horizontal(centro - c.global_position).normalized() if Regras.distancia_h(centro, c.global_position) > 0.1 else c.frente
				for k in int(t.count):
					var d: Vector3 = frente.rotated(Vector3.UP, TAU * k / t.count) * b.radius_m * 0.8
					_criar_zona(c, m, no_chao(centro + d), b.radius_m * t.size_factor, maxf(roundf(b.damage * 0.8), 1.0))
		"wall":
			_criar_parede(c, m, b, lista)
		"beam":
			c.estado.canal_s = b.duration_s
			feixes.append({"c": c, "m": m, "tique": 0.0, "ate": c.torso() + c.frente, "no": MagiaVisual.feixe(self, m)})
		"rain":
			var centro := mirar_chao(c, b.reach_m)
			var segue := not Magia.toque(m, "perseguir").is_empty()
			var n := int(b.count)
			for k in n:
				# Espiral do girassol, fora de ordem: cobre a roda sem sorteio, igual para todos.
				var j := (k * 5 + 2) % n
				var p: Vector3 = centro + Vector3.FORWARD.rotated(Vector3.UP, j * 2.39996) * b.radius_m * sqrt((j + 0.5) / n)
				estouros.append({"c": c, "m": m, "pos": no_chao(p), "raio": b.blast_m, "dano": b.damage, "em": b.fall_s + b.duration_s * k / n, "cai": true, "segue": segue, "centro": centro})
			_marcar_estouro(c, m, centro, b.damage * 2.0)
			if not Magia.toque(m, "explodir").is_empty():
				estouros[-1].em = b.fall_s + b.duration_s
		"trap":
			var centro := mirar_chao(c, b.reach_m)
			var t := Magia.toque(m, "dividir")
			var minhas := armadilhas.filter(func(x): return x.c == c)
			while not minhas.is_empty() and minhas.size() >= int(b["max"]):
				var velha: Dictionary = minhas.pop_front()
				armadilhas.erase(velha)
				_soltar(velha)
			if t.is_empty():
				_armar(c, m, centro, b.damage, b.blast_m)
			else:
				for k in int(t.count):
					_armar(c, m, no_chao(centro + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / t.count) * b.blast_m * 0.8), roundf(b.damage * t.factor), b.blast_m * t.size_factor)
		"shield":
			for x in lista:
				if x.estado.vivo() and (x == c or c.estado.equipe >= 0 and x.estado.equipe == c.estado.equipe) and Regras.distancia_h(x.global_position, c.global_position) <= b.radius_m:
					x.estado.escudo_magia = m
		"dash":
			var dir := Regras.horizontal(c.intencao.mover)
			dir = dir.normalized() if dir.length() > 0.1 else c.frente
			c.estado.avancar_com_magia(dir * b.speed_mps, b.dist_m / b.speed_mps)
			c.collision_mask = 1
			_curar_em(c, m, b.damage, c.global_position, 0.5, lista)
			avancos.append({"c": c, "m": m, "feridos": [], "no": MagiaVisual.rastro(self, c, m), "antes": c.global_position})
	return r


func _armar(c: Combatente, m: Dictionary, pos: Vector3, dano: float, raio: float) -> void:
	armadilhas.append({"c": c, "m": m, "pos": pos, "dano": dano, "raio": raio, "arma": m.trap.arm_s, "resta": m.trap.duration_s, "no": MagiaVisual.armadilha(self, pos, m)})


func _marcar_estouro(c: Combatente, m: Dictionary, pos: Vector3, dano: float, raio := 0.0) -> void:
	var t := Magia.toque(m, "explodir")
	if not t.is_empty():
		estouros.append({"c": c, "m": m, "pos": pos, "raio": maxf(raio, t.radius_m), "dano": roundf(dano * t.factor), "em": t.delay_s})


func _criar_zona(c: Combatente, m: Dictionary, pos: Vector3, raio: float, dano: float) -> void:
	var b: Dictionary = m.zone
	zonas.append({"c": c, "m": m, "pos": pos, "raio": raio, "dano": dano, "resta": b.duration_s, "tique": b.tick_s, "no": MagiaVisual.zona(self, pos, raio, b.duration_s, m)})


func _criar_parede(c: Combatente, m: Dictionary, b: Dictionary, lista: Array[Combatente]) -> void:
	var centro := mirar_chao(c, b.reach_m)
	if Regras.distancia_h(centro, c.global_position) < 2.0:
		centro = no_chao(c.global_position + c.frente * 2.0)
	var dir := Regras.horizontal(centro - c.global_position).normalized()
	var lado := dir.cross(Vector3.UP)
	var solida: bool = Magia.elemento(m).params.get("solid", 0) > 0
	var n := maxi(roundi(b.length_m), 1)
	var pontos := []
	var corpos := []
	var espaco := get_world_3d().direct_space_state
	for k in n:
		var p := no_chao(centro + lado * (k - (n - 1) / 2.0) * (b.length_m / n))
		if absf(p.y - centro.y) > 2.5:
			continue
		# Não nasce dentro de muro nem de gente.
		var q := PhysicsShapeQueryParameters3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(b.length_m / n * 0.8, 1.2, 0.5)
		q.shape = caixa
		q.transform = Transform3D(Basis.looking_at(dir), p + Vector3.UP * 1.1)
		q.collision_mask = 1
		if not espaco.intersect_shape(q, 1).is_empty():
			continue
		if solida and lista.any(func(x): return x.estado.vivo() and Regras.distancia_h(x.global_position, p) < 0.95 and absf(x.global_position.y - p.y) < 2.5):
			continue
		pontos.append(p)
	var w := {"c": c, "m": m, "pontos": pontos, "dir": dir, "resta": b.duration_s, "tique": b.tick_s, "hp": b.hp, "solida": solida, "corpos": corpos}
	if solida:
		for p in pontos:
			var corpo := StaticBody3D.new()
			var f := CollisionShape3D.new()
			var cx := BoxShape3D.new()
			cx.size = Vector3(b.length_m / n, b.height_m, 0.6)
			f.shape = cx
			f.position.y = b.height_m / 2.0
			corpo.add_child(f)
			corpo.position = p
			corpo.basis = Basis.looking_at(dir)
			corpo.set_meta("parede", w)
			add_child(corpo)
			corpos.append(corpo)
	w.no = MagiaVisual.parede(self, pontos, dir, b.length_m / n, b.height_m, b.duration_s, m)
	paredes.append(w)


# --- A cada passo ---

func passo(delta: float, lista: Array[Combatente]) -> Array:
	var r := []
	for c in lista:
		var q: Dictionary = c.estado.passo_queima(delta)
		if not q.is_empty() and is_instance_valid(q.por):
			r.append({"atacante": lista.find(q.por), "alvo": lista.find(c), "guardado": false, "arma": q.magia, "leve": true, "dano": q.dano})
	for z in zonas.duplicate():
		z.resta -= delta
		z.tique -= delta
		if z.tique <= 0.0:
			z.tique += z.m.zone.tick_s
			for b in _alvos(z.c, lista):
				if Regras.distancia_h(b.global_position, z.pos) <= z.raio + b.estado.raio and absf(b.global_position.y - z.pos.y) < 2.6:
					r.append_array(_ferir(z.c, z.m, b, z.dano, z.pos, lista, PESO_TIQUE, z.pos))
			ajudas.em_volta(z.c, z.pos, z.raio, z.dano)
			_curar_em(z.c, z.m, z.dano, z.pos, z.raio, lista)
			if resolver.objetos:
				resolver.objetos.explodir(z.pos + Vector3.UP * 0.4, z.raio, z.dano * fator_madeira(z.m))
			MagiaVisual.tique(self, z.pos, z.raio, z.m)
		if z.resta <= 0.0:
			zonas.erase(z)
			_soltar(z)
			_fim(z.c, z.m, z.pos, z.dano * 4.0, z.raio)
	for w in paredes.duplicate():
		w.resta -= delta
		w.tique -= delta
		if w.tique <= 0.0:
			w.tique += w.m.wall.tick_s
			for b in _alvos(w.c, lista):
				if w.pontos.any(func(p): return Regras.distancia_h(p, b.global_position) < 0.65 + b.estado.raio and absf(p.y - b.global_position.y) < w.m.wall.height_m):
					r.append_array(_ferir(w.c, w.m, b, w.m.wall.damage, b.global_position, lista, PESO_TIQUE))
		if w.resta <= 0.0 or w.hp <= 0.0:
			paredes.erase(w)
			_soltar(w)
			if w.hp <= 0.0 and not w.pontos.is_empty():
				MagiaVisual.quebrar(self, w.pontos, w.m)
			if not w.pontos.is_empty():
				_fim(w.c, w.m, w.pontos[w.pontos.size() / 2], w.m.wall.damage * 2.0, w.m.wall.length_m / 2.0)
	for a in avancos.duplicate():
		var c: Combatente = a.c
		for b in _alvos(c, lista):
			if not a.feridos.has(b) and _dist_trecho(a.antes, c.global_position, b.global_position) <= a.m.dash.radius_m + b.estado.raio and absf(b.global_position.y - c.global_position.y) < 2.2 and CombatResolver.tem_visao(c, b):
				a.feridos.append(b)
				r.append_array(_ferir(c, a.m, b, a.m.dash.damage, a.antes, lista))
		a.antes = c.global_position
		if c.estado.avanco_s <= 0.0 or not c.estado.vivo():
			c.collision_mask = 3
			avancos.erase(a)
			_soltar(a)
			if resolver.objetos:
				resolver.objetos.explodir(c.torso(), a.m.dash.radius_m + 0.6, a.m.dash.damage * fator_madeira(a.m))
			ajudas.em_volta(c, c.global_position, a.m.dash.radius_m + 0.8, a.m.dash.damage)
			_fim(c, a.m, c.global_position, a.m.dash.damage, 0.0, 0.05)
	for f in feixes.duplicate():
		r.append_array(_passo_feixe(f, delta, lista))
	for a in armadilhas.duplicate():
		a.arma -= delta
		a.resta -= delta
		var pisou: bool = a.arma <= 0.0 and _alvos(a.c, lista).any(func(b): return Regras.distancia_h(b.global_position, a.pos) <= a.m.trap.radius_m + b.estado.raio and absf(b.global_position.y - a.pos.y) < 2.0)
		if pisou:
			Sons.tocar_em(a.c, a.pos + Vector3.UP * 1.2, "fm_armadilha_dispara")
			estouros.append({"c": a.c, "m": a.m, "pos": a.pos, "raio": a.raio, "dano": a.dano, "em": 0.0})
			_fim(a.c, a.m, a.pos, a.dano, a.raio, 0.6)
		if pisou or a.resta <= 0.0:
			armadilhas.erase(a)
			_soltar(a)
	r.append_array(ajudas.passo(delta, lista))
	_passo_escudos(lista)
	for e in estouros.duplicate():
		e.em -= delta
		if e.get("cai", false) and e.em <= e.m.rain.fall_s:
			e.cai = false
			if e.segue:
				var perto: Combatente
				for b in _alvos(e.c, lista):
					if Regras.distancia_h(b.global_position, e.centro) < e.m.rain.radius_m + 3.0 and (perto == null or Regras.distancia_h(b.global_position, e.pos) < Regras.distancia_h(perto.global_position, e.pos)):
						perto = b
				if perto:
					e.pos = no_chao(perto.global_position)
			MagiaVisual.cair(self, e.pos, e.raio, e.m.rain.fall_s, e.m)
		if e.em > 0.0:
			continue
		estouros.erase(e)
		for b in _alvos(e.c, lista):
			if Regras.distancia_h(b.global_position, e.pos) <= e.raio + b.estado.raio and absf(b.global_position.y - e.pos.y) < 2.6:
				r.append_array(_ferir(e.c, e.m, b, e.dano, e.pos, lista))
		ajudas.em_volta(e.c, e.pos, e.raio, e.dano)
		if resolver.objetos:
			resolver.objetos.explodir(e.pos + Vector3.UP * 0.8, e.raio, e.dano * fator_madeira(e.m))
		MagiaVisual.impacto(self, e.pos + Vector3.UP * 0.6, e.raio, e.m)
	return r


func _fim(c: Combatente, m: Dictionary, pos: Vector3, dano: float, raio := 0.0, em := 0.0) -> void:
	var t := Magia.toque(m, "explodir")
	if not t.is_empty():
		estouros.append({"c": c, "m": m, "pos": pos, "raio": maxf(raio, t.radius_m), "dano": roundf(dano * t.factor), "em": em})


static func _dist_trecho(a: Vector3, b: Vector3, p: Vector3) -> float:
	return Regras.distancia_h(Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z)), p)


func _passo_feixe(f: Dictionary, delta: float, lista: Array[Combatente]) -> Array:
	var r := []
	var c: Combatente = f.c
	var b: Dictionary = f.m.beam
	var de := c.torso() + c.frente * 0.45
	if c.estado.canal_s <= 0.0 or not c.estado.vivo() or c.estado.congelado_s > 0.0:
		feixes.erase(f)
		_soltar(f)
		_fim(c, f.m, no_chao(f.ate), b.damage * 4.0)
		return r
	var alvo: Vector3 = c.intencao.mira if c.intencao.mira != Vector3.ZERO else de + c.frente * 10.0
	var dir := (alvo - de).normalized()
	if Regras.horizontal(dir).dot(c.frente) < 0.35:
		dir = c.frente
	var ate: Vector3 = de + dir * b.reach_m
	var bate := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, 1))
	if bate:
		ate = bate.position
	f.ate = ate
	MagiaVisual.mover_feixe(f.no, de, ate)
	f.tique -= delta
	if f.tique <= 0.0:
		f.tique += b.tick_s
		for x in _alvos(c, lista):
			if Regras.trecho_atinge(de, ate, x.global_position, x.estado.raio + b.radius_m, x.altura()) >= 0.0:
				r.append_array(_ferir(c, f.m, x, b.damage, de, lista, PESO_TIQUE * 0.7))
		var aj := ajudas.no_trecho(c, de, ate, b.radius_m)
		if not aj.is_empty():
			ajudas.ferir(aj.a, b.damage)
		if bate:
			if resolver.objetos:
				resolver.objetos.ferir(bate.collider.get_meta("modulo", -1), b.damage * fator_madeira(f.m), dir * 0.3)
			if bate.collider.has_meta("parede"):
				ferir_parede(bate.collider.get_meta("parede"), b.damage)
		if Magia.elemento(f.m).get("params", {}).has("heal_factor"):
			_curar_em(c, f.m, b.damage * 0.6, c.global_position, 0.5, lista)
	return r


## Escudo com elemento que acabou ou foi quebrado.
func _passo_escudos(lista: Array[Combatente]) -> void:
	for c in lista:
		if not c.estado.escudo_magia.is_empty() and c.estado.escudo <= 0:
			_fim(c, c.estado.escudo_magia, c.global_position, c.estado.escudo_magia.shield.retort * 3.0)
			c.estado.escudo_magia = {}


## Quem bate de perto num escudo com elemento leva o troco.
func troco(impactos: Array, lista: Array[Combatente]) -> Array:
	var r := []
	for i in impactos:
		if i.atacante < 0 or i.atacante == i.alvo or i.get("leve", false) or i.get("troco", false):
			continue
		var c: Combatente = lista[i.alvo]
		var b: Combatente = lista[i.atacante]
		if c.estado.escudo_magia.is_empty() or c.estado.escudo <= 0 or not c.estado.pode_atingir(b.estado) or Regras.distancia_h(c.global_position, b.global_position) > c.estado.escudo_magia.shield.retort_m:
			continue
		var m: Dictionary = c.estado.escudo_magia
		var vem := _ferir(c, m, b, m.shield.retort, c.global_position, lista)
		for x in vem:
			x.troco = true
		r.append_array(vem)
		MagiaVisual.impacto(self, b.torso(), 0.9, m)
	return r


## O vento apaga áreas e paredes de fogo dos adversários.
func _apagar_fogo(c: Combatente, m: Dictionary, onde: Vector3, raio: float) -> void:
	if not Magia.elemento(m).get("params", {}).has("pull_m"):
		return
	for z in zonas:
		if z.c != c and Magia.elemento(z.m).params.has("burn_s") and Regras.distancia_h(z.pos, onde) < raio + z.raio:
			z.resta = 0.0
	for w in paredes:
		if w.c != c and Magia.elemento(w.m).params.has("burn_s") and w.pontos.any(func(p): return Regras.distancia_h(p, onde) < raio):
			w.resta = 0.0


# --- Paredes e objetos apanham ---

func ferir_parede(w: Dictionary, dano: float) -> void:
	w.hp -= dano


func bater(c: Combatente) -> void:
	var e := c.estado
	if e.fase != EstadoCombate.Fase.ATIVA or e.a_distancia():
		return
	ajudas.bater(c)
	for w in paredes:
		if not w.solida or w.get("golpe_%d" % e.uid, -1) == e.golpes:
			continue
		for p in w.pontos:
			if Regras.no_alcance(c.global_position, e.dir_golpe, p, e.arma_atual().reach_m + 0.4, maxf(e.arma_atual().arc_deg, 60.0)) and absf(p.y - c.global_position.y) < 2.5:
				w["golpe_%d" % e.uid] = e.golpes
				ferir_parede(w, e.arma_atual().damage)
				Efeitos.faisca_parede(self, p + Vector3.UP * 1.2)
				break


func _ferir_objetos_cone(c: Combatente, m: Dictionary, b: Dictionary) -> void:
	if not resolver.objetos:
		return
	for i in resolver.objetos.em_volta(c.torso(), b.reach_m):
		var p: Vector3 = resolver.objetos.ponto(i, c.torso())
		if Regras.no_alcance(c.global_position, c.frente, p, b.reach_m, b.arc_deg) and resolver.objetos.exposto(i, c.torso()):
			resolver.objetos.ferir(i, b.damage * fator_madeira(m), c.frente)


# --- Consultas ---

## Chão sob um ponto: procura de pouco acima para baixo.
func no_chao(p: Vector3) -> Vector3:
	return chao_em(get_world_3d(), p)


static func chao_em(mundo: World3D, p: Vector3) -> Vector3:
	var r := mundo.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p + Vector3.DOWN * 12.0, 1))
	return r.position if r else p


func mirar_chao(c: Combatente, alcance: float) -> Vector3:
	return ponto_mirado(c, alcance)


## Onde uma área ou parede cairia agora: o ponto da mira, dentro do alcance e antes da primeira parede.
static func ponto_mirado(c: Combatente, alcance: float) -> Vector3:
	var alvo: Vector3 = c.intencao.mira if c.intencao.mira != Vector3.ZERO else c.global_position + c.frente * alcance * 0.6
	var d := (alvo - c.global_position)
	if Regras.horizontal(d).length() > alcance:
		d *= alcance / Regras.horizontal(d).length()
	var de := c.torso()
	var ate := c.global_position + d + Vector3.UP * 0.4
	var r := c.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, 1))
	if r:
		ate = r.position + (de - ate).normalized() * 0.4
	return chao_em(c.get_world_3d(), ate)


## Há uma parede mágica sólida logo à frente?
func barrado(de: Vector3, dir: Vector3) -> bool:
	if paredes.is_empty() or dir.length_squared() < 0.01:
		return false
	for w in paredes:
		if w.solida and w.pontos.any(func(p): return Regras.distancia_h(p, de) < 1.7 and Regras.horizontal(p - de).normalized().dot(dir.normalized()) > 0.5):
			return true
	return false


## Para onde fugir da área inimiga em que `c` está pisando. ZERO = não está em nenhuma.
func saida(c: Combatente) -> Vector3:
	for z in zonas:
		if z.c != c and z.c.estado.pode_atingir(c.estado) and Regras.distancia_h(c.global_position, z.pos) < z.raio + 0.5 and absf(c.global_position.y - z.pos.y) < 2.6:
			var d := Regras.horizontal(c.global_position - z.pos)
			return d.normalized() if d.length() > 0.1 else c.frente
	return Vector3.ZERO
