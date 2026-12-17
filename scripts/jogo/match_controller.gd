class_name MatchController
extends Node
## Cria os participantes, decide o resultado e reinicia. Não contém regra de combate.

signal rodada_iniciada(numero: int)
signal rodada_terminada(vencedor: Combatente)   ## null = empate

var arena: Arena
var combatentes: Node3D
var resolver: CombatResolver
var rodada := 0
var terminou := false
var vencedor: Combatente
var jogador: Combatente
var so_bots := false
var em_ciclo := false          ## recomeça sozinho (medição e demonstração)
var espectador: Espectador


func montar(a: Arena, c: Node3D, r: CombatResolver) -> void:
	arena = a
	combatentes = c
	resolver = r
	resolver.caidos.connect(_ao_cairem)
	resolver.impacto.connect(_ao_impactar)


## Participante mostrado no HUD: o jogador ou quem o espectador segue.
func em_foco() -> Combatente:
	if is_instance_valid(jogador):
		return jogador
	return espectador.alvo if espectador and is_instance_valid(espectador.alvo) else null


func iniciar_rodada() -> void:
	rodada += 1
	terminou = false
	vencedor = null
	jogador = null
	resolver.limpar()
	for c in combatentes.get_children():
		combatentes.remove_child(c)
		c.queue_free()
	var cat: Catalogo = Dados.catalogo
	var ator: Dictionary = cat.lista("actors")[0]
	var pontos := arena.inicios()
	var modelos := ["cavaleiro", "esqueleto_guerreiro"]
	for i in 2:
		var est := EstadoCombate.new(ator, cat)
		var c := Combatente.new()
		c.name = "Jogador" if i == 0 else "Bot"
		c.configurar(est, modelos[i])
		combatentes.add_child(c)
		c.global_position = pontos[i]
		c.olhar_para(pontos[1 - i] - pontos[i])
		resolver.registrar(c)
		if i == 0 and not so_bots:
			est.nome = "Você"
			jogador = c
			var pi := PlayerInput.new()
			pi.montar(c)
			c.controlador = pi
		else:
			est.nome = "Esqueleto" if i == 1 else "Cavaleiro"
			# Espada nas rodadas ímpares, martelo nas pares, antes de liberar o controle.
			est.trocar_arma((rodada + 1) % 2)
			var bot := BotBrain.new()
			bot.montar(c, resolver, rodada * 100 + i)
			c.controlador = bot
	rodada_iniciada.emit(rodada)


func _ao_cairem(_lista: Array) -> void:
	if terminou:
		return
	var vivos := resolver.participantes.filter(func(c): return c.estado.vivo())
	if vivos.size() > 1:
		return
	terminou = true
	vencedor = vivos[0] if vivos.size() == 1 else null
	for c in resolver.participantes:
		c.controles_ativos = false
	if vencedor and vencedor.visual:
		vencedor.visual.comemorar()
	rodada_terminada.emit(vencedor)
	if em_ciclo:
		await get_tree().create_timer(2.0).timeout
		iniciar_rodada()


func _ao_impactar(a: Combatente, b: Combatente, dano: int, _guardado: bool) -> void:
	if is_instance_valid(jogador) and (a == jogador or b == jogador) and jogador.controlador is PlayerInput:
		jogador.controlador.tremer(dano / 60.0 * (1.0 if b == jogador else 0.55))


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("reiniciar"):
		iniciar_rodada()
