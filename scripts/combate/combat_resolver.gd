class_name CombatResolver
extends Node
## Processa todos os participantes a cada passo de física, na mesma ordem:
## intenções → movimento → tempos → acertos do passo → dano → mortes.

signal impacto(atacante: Combatente, alvo: Combatente, dano: int, guardado: bool)
signal caidos(lista: Array)          ## Combatentes que caíram neste passo (empate se mais de um)
signal golpe_iniciado(quem: Combatente)

var participantes: Array[Combatente] = []
var ativo := true


func _ready() -> void:
	process_physics_priority = -10  # antes dos corpos e dos demais nós


func registrar(c: Combatente) -> void:
	if not participantes.has(c):
		participantes.append(c)


func remover(c: Combatente) -> void:
	participantes.erase(c)


func limpar() -> void:
	participantes.clear()


func _physics_process(delta: float) -> void:
	if ativo:
		passo(delta)


func passo(delta: float) -> void:
	var lista := participantes.filter(func(c): return is_instance_valid(c))
	for c in lista:
		var antes: int = c.estado.fase
		c.estado.aplicar(c.coletar_intencao(), c.frente)
		if antes != EstadoCombate.Fase.PREPARO and c.estado.fase == EstadoCombate.Fase.PREPARO:
			golpe_iniciado.emit(c)
	if lista.is_empty():
		return
	# Mover antes de avançar os tempos: a esquiva de 0,25 s ocupa 15 passos inteiros (2,5 m).
	for c in lista:
		c.mover(delta)
	for c in lista:
		c.estado.avancar(delta)
	var dados := []
	for c in lista:
		dados.append({"estado": c.estado, "pos": c.global_position, "frente": c.frente})
	var impactos := Regras.impactos_do_passo(dados, _visao.bind(lista), lista[0].estado.combate)
	var idx_caidos := Regras.aplicar_impactos(dados, impactos)
	for imp in impactos:
		var alvo: Combatente = lista[imp.alvo]
		alvo.ao_ser_atingido(imp.dano, imp.guardado)
		impacto.emit(lista[imp.atacante], alvo, imp.dano, imp.guardado)
	if not idx_caidos.is_empty():
		var quem := []
		for i in idx_caidos:
			quem.append(lista[i])
		caidos.emit(quem)


## Linha de visão entre os torsos, só contra o cenário (camada 1).
func _visao(_pa: Vector3, _pb: Vector3, i: int, j: int, lista: Array) -> bool:
	return tem_visao(lista[i], lista[j])


static func tem_visao(a: Combatente, b: Combatente) -> bool:
	var espaco := a.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(a.torso(), b.torso(), 1)
	return espaco.intersect_ray(q).is_empty()
