extends BaseTeste
## Movimento (Marco 7, sessão 1): aceleração curta, corrida, pulo com tolerância e pulo guardado, agachar, e os bots
## usando as mesmas intenções.


class Controle extends Node:
	var i := Intencao.new()
	func ler_intencao() -> Intencao:
		var r := i
		i = Intencao.new()
		i.mover = r.mover
		i.olhar = r.olhar
		i.correr = r.correr
		i.agachar = r.agachar
		i.guardar = r.guardar
		return r


var _mundo: Node3D


func _caixa(pos: Vector3, tam: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	f.shape = s
	b.add_child(f)
	_mundo.add_child(b)
	b.global_position = pos


func _montar() -> Array:
	_mundo = Node3D.new()
	arvore.root.add_child(_mundo)
	_caixa(Vector3(0, -0.5, 0), Vector3(80, 1, 80))
	var c := Combatente.new()
	var e := EstadoCombate.new(catalogo().ator("actor.duelista"), catalogo())
	c.configurar(e, "cavaleiro")
	var k := Controle.new()
	c.controlador = k
	c.add_child(k)
	_mundo.add_child(c)
	c.global_position = Vector3(0, 0.05, 0)
	c.olhar_para(Vector3.FORWARD)
	return [c, k]


## Um passo de física do corpo, como o CombatResolver faz.
func _passos(c: Combatente, n: int) -> void:
	for j in n:
		await arvore.physics_frame
		c.coletar_intencao()
		c.estado.aplicar(c.intencao, c.frente)
		c.mover(DT)
		c.estado.avancar(DT)


func _desmontar() -> void:
	_mundo.queue_free()
	await arvore.process_frame


func _vel(c: Combatente) -> float:
	return Regras.horizontal(c.velocity).length()


func test_aceleracao_e_corrida() -> void:
	var r := await _montar()
	var c: Combatente = r[0]
	var k: Controle = r[1]
	var cb := c.estado.combate
	await _passos(c, 10)
	certo(c.is_on_floor(), "começa no chão")
	k.i.mover = Vector3.FORWARD
	k.i.olhar = Vector3.FORWARD
	await _passos(c, 1)
	var v1 := _vel(c)
	certo(v1 > 0.3 and v1 < c.estado.velocidade * 0.5, "no primeiro passo ainda está acelerando (%.2f m/s)" % v1)
	await _passos(c, 12)
	perto(_vel(c), c.estado.velocidade, 0.05, "em 0,2 s chega à velocidade de andar")
	k.i.correr = true
	await _passos(c, 20)
	certo(c.estado.correndo, "Shift andando para a frente: correndo")
	perto(_vel(c), c.estado.velocidade * cb.sprint_factor, 0.05, "corrida")
	k.i.mover = Vector3.RIGHT
	await _passos(c, 20)
	certo(not c.estado.correndo, "de lado não corre")
	perto(_vel(c), c.estado.velocidade, 0.05, "de lado, só anda")
	k.i.mover = Vector3.FORWARD
	k.i.guardar = true
	await _passos(c, 20)
	certo(not c.estado.correndo, "na guarda não corre")
	k.i.guardar = false
	k.i.correr = false
	k.i.mover = Vector3.ZERO
	await _passos(c, 1)
	certo(_vel(c) > 0.1, "freia em vez de parar no mesmo instante")
	await _passos(c, 12)
	perto(_vel(c), 0.0, 0.01, "e para em uma fração de segundo")
	await _desmontar()


func test_pulo() -> void:
	var r := await _montar()
	var c: Combatente = r[0]
	var k: Controle = r[1]
	var cb := c.estado.combate
	await _passos(c, 10)
	var y0 := c.global_position.y
	k.i.pular = true
	await _passos(c, 1)
	certo(c.velocity.y > 0.0 and c.estado.pulos == 1, "Espaço: sobe")
	var alto := y0
	var ar := 0
	for j in 120:
		await _passos(c, 1)
		alto = maxf(alto, c.global_position.y)
		if j == 18:
			k.i.pular = true      # no alto do pulo: não pula de novo no ar
		if c.is_on_floor():
			break
		ar += 1
	var esperado: float = cb.jump_mps * cb.jump_mps / (2.0 * Combatente.GRAVIDADE)
	perto(alto - y0, esperado, 0.12, "altura do pulo")
	igual(c.estado.pulos, 1, "no ar não pula de novo")
	certo(c.is_on_floor() and absf(c.global_position.y - y0) < 0.05, "volta ao chão")
	perto(ar / 60.0, 2.0 * cb.jump_mps / Combatente.GRAVIDADE, 0.1, "tempo no ar")
	# pulo guardado: apertou um instante antes de tocar o chão
	k.i.pular = true
	await _passos(c, 1)
	for j in 120:
		await _passos(c, 1)
		if c.velocity.y < 0.0 and c.global_position.y - y0 < 0.25:
			k.i.pular = true
			break
	for j in 20:
		await _passos(c, 1)
		if c.estado.pulos == 3:
			break
	igual(c.estado.pulos, 3, "Espaço pouco antes de tocar o chão: pula assim que toca")
	for j in 120:
		await _passos(c, 1)
		if c.is_on_floor():
			break
	# durante o golpe não pula
	c.estado.atacar(Vector3.FORWARD)
	k.i.pular = true
	await _passos(c, 1)
	igual(c.estado.pulos, 3, "no meio do golpe não pula")
	await _passos(c, 90)
	# pula por cima de uma caixa de 0,9 m
	_caixa(Vector3(0, 0.45, -3.0), Vector3(3, 0.9, 1.0))
	c.global_position = Vector3(0, 0.05, 0)
	await _passos(c, 5)
	k.i.mover = Vector3.FORWARD
	k.i.olhar = Vector3.FORWARD
	await _passos(c, 18)
	k.i.pular = true
	await _passos(c, 50)
	certo(c.global_position.z < -3.4, "passou por cima da caixa de 0,9 m (z = %.2f)" % c.global_position.z)
	await _desmontar()


func test_beirada_tolerancia() -> void:
	var r := await _montar()
	var c: Combatente = r[0]
	var k: Controle = r[1]
	_mundo.get_child(0).queue_free()      # troca o chão por uma plataforma com beirada em z = -2
	await arvore.physics_frame
	_caixa(Vector3(0, -0.5, 18.0), Vector3(10, 1, 40))
	c.global_position = Vector3(0, 0.05, 0)
	await _passos(c, 10)
	k.i.mover = Vector3.FORWARD
	k.i.olhar = Vector3.FORWARD
	var saiu := -1
	for j in 120:
		await _passos(c, 1)
		if not c.is_on_floor() and saiu < 0:
			saiu = j
			await _passos(c, 3)      # 50 ms depois de sair da beirada
			k.i.pular = true
			await _passos(c, 1)
			break
	certo(saiu >= 0, "saiu da plataforma")
	igual(c.estado.pulos, 1, "pulo logo depois de sair da beirada ainda vale")
	certo(c.velocity.y > 0.0, "e sobe")
	await _desmontar()


func test_agachar() -> void:
	var r := await _montar()
	var c: Combatente = r[0]
	var k: Controle = r[1]
	var cb := c.estado.combate
	await _passos(c, 10)
	var torso0 := c.torso().y
	var alt0 := c.altura()
	k.i.agachar = true
	k.i.mover = Vector3.FORWARD
	k.i.olhar = Vector3.FORWARD
	k.i.correr = true
	await _passos(c, 20)
	certo(c.estado.agachado, "Ctrl: agachado")
	certo(not c.estado.correndo, "agachado não corre")
	perto(c.altura(), alt0 * cb.crouch_height_factor, 0.001, "mais baixo")
	certo(c.torso().y < torso0 - 0.3, "o tronco (onde os tiros miram) desce")
	perto(_vel(c), c.estado.velocidade * cb.crouch_factor, 0.05, "mais devagar")
	# embaixo de um teto baixo: soltar o Ctrl não levanta
	k.i.mover = Vector3.ZERO
	k.i.correr = false
	await _passos(c, 15)
	_caixa(c.global_position + Vector3(0, 1.45, 0), Vector3(3, 0.2, 3))
	await _passos(c, 2)
	k.i.agachar = false
	await _passos(c, 10)
	certo(c.estado.agachado, "teto baixo: continua agachado")
	c.global_position += Vector3(0, 0, -4)
	await _passos(c, 10)
	certo(not c.estado.agachado, "fora do teto, levanta")
	perto(c.altura(), alt0, 0.001, "de volta à altura inteira")
	# pular agachado levanta
	k.i.agachar = true
	await _passos(c, 5)
	k.i.pular = true
	await _passos(c, 2)
	certo(c.estado.pulos == 1 and not c.estado.agachado, "pular agachado: levanta e pula")
	await _desmontar()


## As teclas novas e o mesmo caminho para os bots.
func test_teclas_e_bots() -> void:
	for a in ["pular", "correr", "agachar", "esquivar"]:
		certo(InputMap.has_action(a), "ação %s" % a)
	igual((InputMap.action_get_events("pular")[0] as InputEventKey).physical_keycode, KEY_SPACE, "Espaço pula")
	igual((InputMap.action_get_events("correr")[0] as InputEventKey).physical_keycode, KEY_SHIFT, "Shift corre")
	igual((InputMap.action_get_events("agachar")[0] as InputEventKey).physical_keycode, KEY_CTRL, "Ctrl agacha")
	igual((InputMap.action_get_events("esquivar")[0] as InputEventKey).physical_keycode, KEY_ALT, "Alt continua esquivando")
	var fonte := (load("res://scripts/combate/bot_brain.gd") as GDScript).source_code
	certo(fonte.contains("i.correr =") and fonte.contains("i.pular = true"), "o bot emite correr e pular pela Intencao")
