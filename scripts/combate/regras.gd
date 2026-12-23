class_name Regras
extends RefCounted
## Lógica de acerto sem cena, para poder ser testada sem abrir o jogo.


static func horizontal(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## Distância horizontal entre centros.
static func distancia_h(a: Vector3, b: Vector3) -> float:
	return horizontal(b - a).length()


## Ângulo (graus) entre a direção `dir` e a direção de `de` para `para`, no plano XZ.
static func angulo_para(de: Vector3, dir: Vector3, para: Vector3) -> float:
	var alvo := horizontal(para - de)
	var d := horizontal(dir)
	if alvo.length_squared() < 0.000001:
		return 0.0
	if d.length_squared() < 0.000001:
		return 180.0
	return rad_to_deg(d.normalized().angle_to(alvo.normalized()))


## Alcance e arco: distância ≤ alcance e ângulo ≤ metade do arco para cada lado.
static func no_alcance(pos_atacante: Vector3, dir_golpe: Vector3, pos_alvo: Vector3,
		alcance: float, arco_graus: float) -> bool:
	if distancia_h(pos_atacante, pos_alvo) > alcance + 0.0001:
		return false
	return angulo_para(pos_atacante, dir_golpe, pos_alvo) <= arco_graus / 2.0 + 0.0001


## A guarda frontal cobre o atacante se ele estiver dentro do arco da guarda,
## medido a partir da frente do defensor.
static func guarda_cobre(pos_defensor: Vector3, frente_defensor: Vector3,
		pos_atacante: Vector3, arco_guarda: float) -> bool:
	return angulo_para(pos_defensor, frente_defensor, pos_atacante) <= arco_guarda / 2.0 + 0.0001


## Dano final: metade arredondada para cima quando a guarda cobre.
static func dano_final(dano: float, guardado: bool, fator_guarda: float) -> int:
	if guardado:
		return int(ceil(dano * fator_guarda - 0.000001))
	return int(round(dano))


## Avalia um passo de física: devolve a lista de impactos válidos sem aplicá-los.
## `participantes`: Array de Dictionary {estado: EstadoCombate, pos: Vector3, frente: Vector3}.
## `visao`: Callable(pos_a: Vector3, pos_b: Vector3, a_idx: int, b_idx: int) -> bool
## Cada impacto: {atacante: int, alvo: int, dano: int, guardado: bool, arma: String}
static func impactos_do_passo(participantes: Array, visao: Callable, _combate: Dictionary = {}) -> Array:
	var impactos := []
	for i in participantes.size():
		var a: EstadoCombate = participantes[i].estado
		if a.fase != EstadoCombate.Fase.ATIVA or a.a_distancia():
			continue
		var arma := a.arma_atual()
		var so_um := not em_area(arma)
		if so_um and a.atingiu_alguem():
			continue      # alvo único: esta execução já acertou alguém
		var escolhido := {}
		for j in participantes.size():
			if i == j:
				continue
			var b: EstadoCombate = participantes[j].estado
			if not b.vivo() or a.ja_atingiu(b.uid) or not a.pode_atingir(b):
				continue
			var pa: Vector3 = participantes[i].pos
			var pb: Vector3 = participantes[j].pos
			if absf(pa.y - pb.y) > a.combate.melee_height_m:  # outro andar
				continue
			if not no_alcance(pa, a.dir_golpe, pb, arma.reach_m, arma.arc_deg):
				continue
			if not visao.call(pa, pb, i, j):
				continue
			var guardado := esta_guardado(b, pb, participantes[j].frente, pa)
			var bruto: float = arma.damage * (a.combate.heavy_damage_factor if a.pesado else 1.0)
			var quebrou := false
			if guardado and not so_um:
				quebrou = not b.aparar(bruto, a.pesado)
				guardado = not quebrou
			var imp := {
				"atacante": i, "alvo": j, "guardado": guardado, "arma": arma.id, "reg": arma, "pesado": a.pesado, "quebrou": quebrou,
				"dano": dano_final(bruto * b.fator_dano_recebido(), guardado, b.guarda().damage_factor),
			}
			if so_um:
				# fica com o mais centrado no golpe; empatando, o mais perto
				var nota := angulo_para(pa, a.dir_golpe, pb) + distancia_h(pa, pb) * 2.0
				if escolhido.is_empty() or nota < float(escolhido.nota):
					escolhido = {"nota": nota, "imp": imp, "uid": b.uid}
				continue
			a.marcar_atingido(b.uid)
			impactos.append(imp)
		if not escolhido.is_empty():
			var ei: Dictionary = escolhido.imp
			var be: EstadoCombate = participantes[ei.alvo].estado
			if ei.guardado and not be.aparar(float(arma.damage) * (a.combate.heavy_damage_factor if a.pesado else 1.0), a.pesado):
				ei.guardado = false      # guarda quebrada: o golpe entra inteiro
				ei.quebrou = true
				ei.dano = dano_final(float(arma.damage) * (a.combate.heavy_damage_factor if a.pesado else 1.0) * be.fator_dano_recebido(), false, 1.0)
			a.marcar_atingido(int(escolhido.uid))
			impactos.append(ei)
	return impactos


## A arma acerta todos na área do golpe (martelo, machado) ou só um alvo (espada, adaga). Sem o campo, pelo arco.
static func em_area(arma: Dictionary) -> bool:
	if arma.has("hits"):
		return String(arma.hits) == "area"
	return float(arma.get("arc_deg", 90.0)) >= 120.0


static func esta_guardado(alvo: EstadoCombate, pos: Vector3, frente: Vector3, origem: Vector3) -> bool:
	return alvo.fase == EstadoCombate.Fase.GUARDA and guarda_cobre(pos, frente, origem, alvo.guarda().arc_deg)


## Trecho reto do projétil contra um corpo vertical (cilindro). Devolve 0..1 no ponto de entrada, ou -1.
static func trecho_atinge(de: Vector3, ate: Vector3, pe: Vector3, raio: float, altura: float) -> float:
	var d := Vector2(ate.x - de.x, ate.z - de.z)
	var f := Vector2(de.x - pe.x, de.z - pe.z)
	var a := d.length_squared()
	var c := f.length_squared() - raio * raio
	var t := 0.0
	if c > 0.0:
		if a < 0.0000001:
			return -1.0
		var b := 2.0 * f.dot(d)
		var disc := b * b - 4.0 * a * c
		if disc < 0.0:
			return -1.0
		t = (-b - sqrt(disc)) / (2.0 * a)
		if t < 0.0 or t > 1.0:
			return -1.0
	var y := lerpf(de.y, ate.y, t)
	return t if y >= pe.y and y <= pe.y + altura else -1.0


## Aplica todos os impactos do passo e só depois resolve as mortes.
## Devolve os índices dos que caíram neste passo.
static func aplicar_impactos(participantes: Array, impactos: Array) -> Array:
	var vivos_antes := []
	for p in participantes:
		vivos_antes.append(p.estado.vivo())
	for imp in impactos:
		participantes[imp.alvo].estado.receber_dano(imp.dano)
	var caidos := []
	for i in participantes.size():
		if vivos_antes[i] and participantes[i].estado.vida <= 0:
			participantes[i].estado.morrer()
			caidos.append(i)
	return caidos
