class_name CombatResolver
extends Node
## Processa todos os participantes a cada passo de física, na mesma ordem:
## intenções → itens → movimento → tempos → projéteis → acertos → zona → dano → mortes.

signal impacto(atacante: Combatente, alvo: Combatente, dano: int, guardado: bool)
signal magia(quem: Combatente, reg: Dictionary)
signal caidos(lista: Array)          ## Combatentes que caíram neste passo (empate se mais de um)
signal eliminado(quem: Combatente, por: Combatente)  ## por = null: zona

var participantes: Array[Combatente] = []
var projeteis: Array[Projetil] = []
var loot: Loot
var zona: Zona
var relevo: Relevo  ## altura do chão para os bots; null = plano
var clima: Clima     ## nulo = visibilidade cheia
var objetos: Objetos ## nulo = nada quebra
var campo := CampoMagico.new()  ## áreas, paredes e avanços mágicos
var _batidos := {}   ## uid -> [golpe, objetos já atingidos por ele]
var ativo := true
var tempo := 0.0


func _ready() -> void:
	process_physics_priority = -10  # antes dos corpos e dos demais nós
	campo.name = "CampoMagico"
	campo.resolver = self
	add_child(campo)


func registrar(c: Combatente) -> void:
	if not participantes.has(c):
		participantes.append(c)


func limpar() -> void:
	campo.limpar()
	participantes.clear()
	for p in projeteis:
		p.queue_free()
	projeteis.clear()
	_batidos.clear()
	tempo = 0.0


func _physics_process(delta: float) -> void:
	if ativo and not participantes.is_empty():
		passo(delta)


func passo(delta: float) -> void:
	tempo += delta
	var lista := participantes
	for c in lista:
		c.estado.aplicar(c.coletar_intencao(), c.frente)
	if loot:
		for c in lista:
			if c.intencao.descartar:
				loot.descartar_arma(c)
			if c.intencao.apanhar:
				loot.apanhar(c)
	campo.ajudas.dar_bonus(lista)
	# Mover antes de avançar os tempos: a esquiva de 0,25 s ocupa 15 passos inteiros (2,5 m).
	for c in lista:
		c.mover(delta)
	var dados := []
	for c in lista:
		c.estado.avancar(delta)
		for k in c.estado.tiros:
			_atirar(c)
		dados.append({"estado": c.estado, "pos": c.global_position, "frente": c.frente})
	var impactos := Regras.impactos_do_passo(dados, func(_a, _b, i, j): return tem_visao(lista[i], lista[j]))
	if objetos:
		for c in lista:
			_bater_em_objetos(c)
	for c in lista:
		if c.estado.conjurou >= 0:
			impactos.append_array(_conjurar(c, Magia.carregada(c.estado.magias[c.estado.conjurou], c.estado.carga), lista))
	for c in lista:
		if c.estado.ativa_saiu != "":
			var h := Habilidades.magia(c.estado.ativa_saiu)
			c.estado.ativa_saiu = ""
			if c.estado.vivo():
				impactos.append_array(_conjurar(c, h, lista))
	for c in lista:
		var i := campo.ajudas.automatica(c, lista)
		if i >= 0:
			c.estado.energia -= c.estado.magias[i].cost
			c.estado.recargas[i] = c.estado.magias[i].cooldown_s
			impactos.append_array(_conjurar(c, c.estado.magias[i], lista))
	impactos.append_array(_mover_projeteis(delta, lista))
	for c in lista:
		campo.bater(c)
	impactos.append_array(campo.passo(delta, lista))
	if zona:
		impactos.append_array(zona.passo(delta, lista))
	impactos.append_array(campo.troco(impactos, lista))
	impactos.append_array(Habilidades.aplicar(impactos, lista, campo))
	campo.ajudas.pesar(impactos, lista)
	var idx_caidos := Regras.aplicar_impactos(dados, impactos)
	for imp in impactos:
		var alvo: Combatente = lista[imp.alvo]
		var quem: Combatente = lista[imp.atacante] if imp.atacante >= 0 else null
		alvo.ao_ser_atingido(imp.dano, imp.guardado, quem, imp.get("arma", ""), imp.get("leve", false))
		impacto.emit(quem, alvo, imp.dano, imp.guardado)
	if idx_caidos.is_empty():
		return
	var quem_caiu := []
	for i in idx_caidos:
		var autor: Combatente = null
		for imp in impactos:
			if imp.alvo == i and imp.atacante >= 0:
				autor = lista[imp.atacante]
		if loot:
			loot.largar_tudo(lista[i])
		quem_caiu.append(lista[i])
		if autor:
			Habilidades.ao_eliminar(autor)
		eliminado.emit(lista[i], autor)
	caidos.emit(quem_caiu)


## O golpe corpo a corpo também pega nos objetos: mesmo alcance e arco, uma vez por golpe.
func _bater_em_objetos(c: Combatente) -> void:
	var e := c.estado
	if e.fase != EstadoCombate.Fase.ATIVA or e.a_distancia():
		return
	var b: Array = _batidos.get(e.uid, [-1, []])
	if b[0] != e.golpes:
		b = [e.golpes, []]
		_batidos[e.uid] = b
	var arma := e.arma_atual()
	var so_um := not Regras.em_area(arma)
	for i in objetos.em_volta(c.torso(), arma.reach_m):
		if b[1].has(i):
			continue
		if so_um and (e.atingiu_alguem() or not b[1].is_empty()):
			return      # alvo único: já acertou alguém ou alguma coisa neste golpe
		var p := objetos.ponto(i, c.torso())
		if Regras.no_alcance(c.global_position, e.dir_golpe, p, arma.reach_m, arma.arc_deg) and objetos.exposto(i, c.torso()):
			b[1].append(i)
			Efeitos.faisca_parede(self, p)
			Sons.tocar_em(self, p, "impacto", -4.0)
			objetos.ferir(i, arma.damage * (e.combate.heavy_damage_factor if e.pesado else 1.0), e.dir_golpe)


## Aplica a operação da magia. Devolve os impactos de dano, que seguem o mesmo caminho dos golpes.
func _conjurar(c: Combatente, m: Dictionary, lista: Array[Combatente]) -> Array:
	var impactos := []
	var alvos := []
	var bloco: Dictionary = m[m.operation]
	match m.operation:
		"projectile":
			var tiro := {"id": m.id, "model": "cajado", "color": m.color, "damage": bloco.damage, "reach_m": bloco.reach_m, "projectile": bloco, "name": m.name, "magia": m, "vfx": m.get("vfx", [])}
			var t := Magia.toque(m, "dividir")
			if t.is_empty():
				_disparar(c, tiro)
			else:
				tiro.damage = maxf(roundf(tiro.damage * t.factor), 1.0)
				for k in int(t.count):
					_disparar(c, tiro, (k - (t.count - 1) / 2.0) * t.spread_deg)
		"shield":
			for b in lista:
				var aliado: bool = b == c or (c.estado.equipe >= 0 and b.estado.equipe == c.estado.equipe)
				if aliado and b.estado.vivo() and Regras.distancia_h(c.global_position, b.global_position) <= bloco.radius_m:
					b.estado.receber_escudo(int(bloco.amount), bloco.duration_s, m.color if m.has("recipe") else "")
					alvos.append(b)
		"pulse":
			for j in lista.size():
				var b := lista[j]
				if b == c or not b.estado.vivo() or not c.estado.pode_atingir(b.estado):
					continue
				if Regras.distancia_h(c.global_position, b.global_position) > bloco.radius_m or not tem_visao(c, b):
					continue
				var g := _guardado(b, c.global_position, m)
				var dir := b.global_position - c.global_position
				b.estado.empurrar(dir if Regras.horizontal(dir).length() > 0.01 else c.frente, bloco.push_m * (0.5 if g else 1.0), not g)
				alvos.append(b)
				if bloco.damage > 0:
					impactos.append({"atacante": lista.find(c), "alvo": j, "guardado": g, "arma": m.id,
						"dano": Regras.dano_final(bloco.damage, g, b.estado.guarda().damage_factor)})
					impactos.append_array(campo.tocar_elemento(c, m, b, bloco.damage, g, lista))
	if m.has("recipe"):
		impactos.append_array(campo.conjurar(c, m, lista))
	if objetos and m.operation == "pulse":
		objetos.explodir(c.torso(), bloco.radius_m, bloco.damage * campo.fator_madeira(m) + bloco.push_m * objetos_por_metro())
	impactos.append_array(_encadear(c, m, alvos, lista, m.operation != "projectile"))
	magia.emit(c, m)
	if c.visual:
		c.visual.conjurou(m)
	return impactos


## Efeitos extras da magia, na ordem em que foram montados: um estado aplicado por um serve de condição ao seguinte.
## Os de `self` valem ao conjurar; os de `hit`, em quem foi atingido (no projétil, só quando ele acerta).
func _encadear(c: Combatente, m: Dictionary, alvos: Array, lista: Array[Combatente], atingiu: bool, so_alvos := false) -> Array:
	var r := []
	for ef in m.get("effects", []):
		if ef.target == "self" and so_alvos or ef.target == "hit" and not atingiu:
			continue
		for b in [c] if ef.target == "self" else alvos:
			if ef.requires == "slow" and b.estado.lento_s <= 0.0:
				continue
			match ef.type:
				"damage":
					if b != c and c.estado.pode_atingir(b.estado):
						r.append({"atacante": lista.find(c), "alvo": lista.find(b), "guardado": false, "arma": m.id, "dano": int(ef.value)})
				"heal":
					b.estado.curar(ef.value)
					Efeitos.cura(b, true)
				"shield":
					b.estado.receber_escudo(int(ef.value), ef.duration_s)
				"push":
					var dir: Vector3 = b.global_position - c.global_position
					b.estado.empurrar(dir if b != c and Regras.horizontal(dir).length() > 0.01 else c.frente, ef.value, b != c)
				"dash":
					var quer := Regras.horizontal(c.intencao.mover)
					c.estado.empurrar(quer if quer.length() > 0.1 else c.frente, ef.value, false)
				"slow":
					b.estado.deixar_lento(ef.value, ef.duration_s)
	return r


## Dano em volta do ponto onde o projétil explodiu, com linha de visão.
func _explodir(p: Projetil, onde: Vector3, direto: int, lista: Array[Combatente]) -> Array:
	var r := []
	var raio: float = p.arma.projectile.get("splash_m", 0.0)
	var fx := Efeitos.vfx(p.arma, "impacto")
	var mg: Dictionary = p.arma.get("magia", {})
	if mg.has("recipe"):
		MagiaVisual.impacto(self, onde, maxf(raio, 1.0), mg)
	else:
		Efeitos.explosao(self, onde, fx.cor, maxf(raio, 1.0) * fx.tam, fx.dur)
		if raio > 0.0:
			Sons.tocar_em(self, onde, "explosao", 0.0 if raio >= 2.0 else -4.0)
	if objetos and raio > 0.0:
		objetos.explodir(onde - p.velocidade.normalized() * 0.15, raio, p.arma.damage * p.arma.projectile.splash_factor * campo.fator_madeira(mg))
	if raio > 0.0:
		campo.ajudas.em_volta(p.dono, onde, raio, p.arma.damage * p.arma.projectile.splash_factor)
	var atingidos := [lista[direto]] if direto >= 0 else []
	for j in lista.size():
		var b := lista[j]
		if raio <= 0.0 or j == direto or b == p.dono or not b.estado.vivo() or not p.dono.estado.pode_atingir(b.estado):
			continue
		if b.torso().distance_to(onde) > raio + b.estado.raio:
			continue
		var de := onde - p.velocidade.normalized() * 0.15
		if not get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, b.torso(), 1)).is_empty():
			continue
		var g := _guardado(b, onde, mg)
		r.append({"atacante": lista.find(p.dono), "alvo": j, "guardado": g, "arma": p.arma.id,
			"dano": Regras.dano_final(p.arma.damage * p.arma.projectile.splash_factor, g, b.estado.guarda().damage_factor)})
		r.append_array(campo.tocar_elemento(p.dono, mg, b, 0.0 if mg.is_empty() else p.arma.damage * p.arma.projectile.splash_factor, g, lista, 0.5))
		atingidos.append(b)
	if p.arma.has("magia"):
		r.append_array(_encadear(p.dono, p.arma.magia, atingidos, lista, true, true))
	return r


## A guarda vale contra magia, menos as de terra.
func _guardado(b: Combatente, de: Vector3, m: Dictionary) -> bool:
	return not Magia.elemento(m).get("params", {}).has("guard_break") and Regras.esta_guardado(b.estado, b.global_position, b.frente, de)


func altura_golpe() -> float:
	return Dados.catalogo.dados.combat.melee_height_m


## Um pulso que só empurra também danifica: dano em objetos por metro de empurrão.
func objetos_por_metro() -> float:
	return Dados.catalogo.dados.combat.object_push_damage


## Tiro da arma na mão: chumbos e dispersão saem do registro dela.
func _atirar(c: Combatente) -> void:
	var a := c.estado.arma_atual()
	var n := int(a.get("shots", 1))
	var abre: float = a.get("spread_deg", 0.0)
	for k in n:
		# Dispersão em disco, repetível: depende só de quem atira, do tiro e do chumbo.
		var h := hash([c.estado.uid, c.estado.disparos, k])
		var r := sqrt(float(h % 1000) / 1000.0) * abre
		var ang := float((h / 1000) % 1000) / 1000.0 * TAU
		_disparar(c, a, r * cos(ang), r * sin(ang))


func _disparar(c: Combatente, arma: Dictionary = c.estado.arma_atual(), giro_graus := 0.0, sobe_graus := 0.0) -> void:
	var de := c.torso()
	var alvo: Vector3 = c.intencao.mira if c.intencao.mira != Vector3.ZERO else de + c.frente * 10.0
	var dir := (alvo - de).normalized()
	# O tiro não pode sair para trás do corpo.
	if Regras.horizontal(dir).dot(c.frente) < 0.2:
		dir = c.frente
	dir = dir.rotated(Vector3.UP, deg_to_rad(giro_graus))
	if sobe_graus != 0.0 and absf(dir.y) < 0.98:
		dir = dir.rotated(dir.cross(Vector3.UP).normalized(), deg_to_rad(sobe_graus))
	lancar(c, arma, de, dir)


func lancar(c: Combatente, arma: Dictionary, de: Vector3, dir: Vector3) -> void:
	var p := Projetil.new()
	p.montar(c, arma, de, dir)
	add_child(p)
	projeteis.append(p)


func _mover_projeteis(delta: float, lista: Array[Combatente]) -> Array:
	var impactos := []
	var voando: Array[Projetil] = projeteis.duplicate()
	for p in voando:
		var dom := Forja.passiva(p.arma.get("passive", ""))
		if p.arma.has("magia") or dom.has("homing"):
			_perseguir(p, delta, lista)
		var de := p.global_position
		p.velocidade.y -= p.arma.projectile.gravity * delta
		var ate := de + p.velocidade * delta
		var q := PhysicsRayQueryParameters3D.create(de, ate, 1)
		var parede := p.get_world_3d().direct_space_state.intersect_ray(q)
		if parede:
			ate = parede.position
		var melhor := 2.0
		var atingido := -1
		for j in lista.size():
			var b := lista[j]
			if b == p.dono or not b.estado.vivo() or not p.dono.estado.pode_atingir(b.estado) or p.furados.has(b.estado.uid):
				continue
			var t := Regras.trecho_atinge(de, ate, b.global_position, b.estado.raio + p.arma.projectile.radius_m, b.altura())
			if t >= 0.0 and t < melhor:
				melhor = t
				atingido = j
		var aj := campo.ajudas.no_trecho(p.dono, de, ate, p.arma.projectile.radius_m)
		if not aj.is_empty() and aj.t < melhor:
			campo.ajudas.ferir(aj.a, p.arma.damage)
			atingido = -1
			parede = {}
			ate = de.lerp(ate, aj.t)
		else:
			aj = {}
		if atingido >= 0:
			var b := lista[atingido]
			var guardado := _guardado(b, b.global_position - p.velocidade, p.arma.get("magia", {}))
			if guardado and not p.arma.has("magia") and not b.estado.aparar(p.arma.damage, false):
				guardado = false      # sem fôlego para aparar o tiro: a guarda quebra
			impactos.append({"atacante": lista.find(p.dono), "alvo": atingido, "guardado": guardado, "arma": p.arma.id, "reg": {} if p.arma.has("magia") else p.arma,
				"dano": Regras.dano_final(p.arma.damage * b.estado.fator_dano_recebido(), guardado, b.estado.guarda().damage_factor)})
		if atingido >= 0 and p.arma.has("magia"):
			impactos.append_array(campo.tocar_elemento(p.dono, p.arma.magia, lista[atingido], p.arma.damage, impactos[-1].guardado, lista, p.arma.get("peso", 1.0)))
		if parede and atingido < 0:
			if not p.arma.has("magia") and p.arma.projectile.get("splash_m", 0.0) == 0.0:
				Sons.tocar_em(self, ate, "flecha_crava" if Sons._familia(p.arma) == "besta" else "bala_parede" if randf() < 0.75 else "ricochete", -2.0)
			if objetos:
				objetos.ferir(parede.collider.get_meta("modulo", -1), p.arma.damage * campo.fator_madeira(p.arma.get("magia", {})), p.velocidade)
			if parede.collider.has_meta("parede"):
				campo.ferir_parede(parede.collider.get_meta("parede"), p.arma.damage)
			if p.quiques < (Magia.toque(p.arma.magia, "ricochetear").get("count", 0) if p.arma.has("magia") else dom.get("bounce", 0)):
				p.quiques += 1
				if not p.arma.has("magia"):
					Sons.tocar_em(self, ate, "granada_quica", -3.0)
				p.velocidade = p.velocidade.bounce(parede.normal)
				p.global_position = ate + parede.normal * 0.1
				p.percorrido += de.distance_to(ate)
				if p.arma.has("magia"):
					MagiaVisual.impacto(self, ate, 0.6, p.arma.magia)
				else:
					Efeitos.faisca_parede(self, ate)
				continue
		if (atingido >= 0 or parede or aj) and p.arma.projectile.has("splash_m"):
			impactos.append_array(_explodir(p, de.lerp(ate, melhor) if atingido >= 0 else ate, atingido, lista))
		p.percorrido += de.distance_to(ate)
		p.global_position = ate
		if parede and atingido < 0:
			Efeitos.faisca_parede(self, ate)
		if atingido >= 0 and not parede and p.furados.size() < dom.get("pierce", 0):
			p.furados.append(lista[atingido].estado.uid)
			atingido = -1
		if atingido >= 0 or parede or aj or p.percorrido > p.arma.reach_m:
			projeteis.erase(p)
			p.queue_free()
	return impactos


## Toque "perseguir": curva para o inimigo mais perto do rumo do projétil.
func _perseguir(p: Projetil, delta: float, lista: Array[Combatente]) -> void:
	var giro: float = Magia.toque(p.arma.magia, "perseguir").get("turn_deg", 0.0) if p.arma.has("magia") else rad_to_deg(Forja.passiva(p.arma.passive).homing)
	if giro <= 0.0:
		return
	var rumo := p.velocidade.normalized()
	var melhor := 0.5
	var alvo: Combatente
	for b in lista:
		if b == p.dono or not b.estado.vivo() or not p.dono.estado.pode_atingir(b.estado):
			continue
		var d := b.torso() - p.global_position
		if d.length() < 22.0 and rumo.dot(d.normalized()) > melhor:
			melhor = rumo.dot(d.normalized())
			alvo = b
	if alvo:
		var quer := (alvo.torso() - p.global_position).normalized()
		var ang := rumo.angle_to(quer)
		if ang > 0.001:
			p.velocidade = rumo.slerp(quer, minf(deg_to_rad(giro) * delta / ang, 1.0)) * p.velocidade.length()


static func tem_visao(a: Combatente, b: Combatente) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a.torso(), b.torso(), 1)
	return a.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
