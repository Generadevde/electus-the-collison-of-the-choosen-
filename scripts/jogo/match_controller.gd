class_name MatchController
extends Node
## Cria os participantes, decide o resultado e reinicia. Não contém regra de combate.

signal rodada_iniciada(numero: int)
signal rodada_terminada(vencedor: Combatente)   ## null = empate
signal aviso(texto: String)

const NOMES := ["Alarico", "Brida", "Caio", "Dalva", "Edgar", "Flora", "Godofredo", "Hilda", "Ivo", "Jacira", "Kael", "Lina", "Morgado", "Nara", "Osvaldo", "Petra", "Quirino", "Rosa", "Sancho", "Tereza", "Ulisses", "Valda", "Xisto", "Zuleica"]

var arena: Arena
var combatentes: Node3D
var resolver: CombatResolver
var config: Dictionary = {}
var rodada := 0
var terminou := false
var vencedor: Combatente
var jogador: Combatente
var espectador: Espectador
var percepcao_jogador: Percepcao
var so_bots := false
var em_ciclo := false          ## recomeça sozinho (medição e demonstração)
var placar := {}               ## uid -> {nome, eliminacoes, dano, tempo, posicao}
var duracao := 0.0
var _prox_percepcao := 0.0


func montar(a: Arena, c: Node3D, r: CombatResolver, cfg := {}) -> void:
	arena = a
	combatentes = c
	resolver = r
	config = cfg if not cfg.is_empty() else Sessao.PADRAO.duplicate()
	resolver.caidos.connect(_ao_cairem)
	resolver.impacto.connect(_ao_impactar)
	resolver.eliminado.connect(_ao_eliminar)


## Participante mostrado no HUD: o jogador ou quem o espectador segue.
func em_foco() -> Combatente:
	if is_instance_valid(jogador) and (jogador.estado.vivo() or not (espectador and espectador.ativa)):
		return jogador
	return espectador.alvo if espectador and is_instance_valid(espectador.alvo) else null


func vivos() -> Array:
	return resolver.participantes.filter(func(c): return c.estado.vivo())


func iniciar_rodada() -> void:
	rodada += 1
	terminou = false
	vencedor = null
	jogador = null
	percepcao_jogador = null
	duracao = 0.0
	placar.clear()
	resolver.limpar()
	if espectador:
		espectador.desativar()
	for c in combatentes.get_children():
		combatentes.remove_child(c)
		c.queue_free()
	var cat: Catalogo = Dados.catalogo
	var rng := RandomNumberGenerator.new()
	rng.seed = (int(config.semente) if int(config.semente) != 0 else randi()) + rodada * 7919
	_preparar_itens_e_zona(cat, rng)
	var ator := cat.ator(config.ator)
	var n := int(config.participantes)
	var pontos := _pontos_de_inicio(n, rng)
	var elenco := Aparencia.PERSONAGENS.keys()
	var nomes := NOMES.duplicate()
	var duelo: bool = config.modo == "duelo"
	for i in n:
		var est := EstadoCombate.new(ator, cat)
		var c := Combatente.new()
		var humano := i == 0 and not so_bots
		c.name = "Jogador" if i == 0 else ("Bot" if i == 1 else "Bot%d" % i)
		var modelo: String = config.modelo if i == 0 else ("esqueleto_guerreiro" if duelo else elenco[rng.randi() % elenco.size()])
		c.configurar(est, modelo)
		combatentes.add_child(c)
		c.global_position = pontos[i]
		c.olhar_para((pontos[1 - i] if n == 2 else Vector3.ZERO) - pontos[i])
		resolver.registrar(c)
		if humano:
			est.nome = "Você"
			jogador = c
			var pi := PlayerInput.new()
			pi.montar(c)
			c.controlador = pi
			percepcao_jogador = Percepcao.new(c, resolver, 4.0)
			c.atingido.connect(func(_d, _g, por): if percepcao_jogador: percepcao_jogador.avisar(por))
		else:
			est.nome = ("Esqueleto" if i == 1 else "Cavaleiro") if duelo else nomes.pop_at(rng.randi() % nomes.size()) if not nomes.is_empty() else "Bot %d" % i
			if duelo:
				# Espada nas rodadas ímpares, martelo nas pares, antes de liberar o controle.
				est.trocar_arma((rodada + 1) % 2)
			var bot := BotBrain.new()
			var perfis := cat.lista("bot_profiles")
			bot.montar(c, resolver, rng.randi(), cat.item(config.dificuldade), {} if duelo else perfis[rng.randi() % perfis.size()], [] if duelo else arena.mapa.areas)
			c.controlador = bot
		placar[est.uid] = {"nome": est.nome, "eliminacoes": 0, "dano": 0, "tempo": 0.0, "posicao": 0}
	if espectador and jogador == null:
		espectador.ativar()
	rodada_iniciada.emit(rodada)


func _preparar_itens_e_zona(cat: Catalogo, rng: RandomNumberGenerator) -> void:
	if resolver.loot:
		resolver.loot.limpar()
	if config.loot:
		if resolver.loot == null:
			resolver.loot = Loot.new()
			resolver.loot.catalogo = cat
			add_child(resolver.loot)
		resolver.loot.distribuir(arena.mapa, rng)
	if resolver.zona:
		resolver.zona.queue_free()
		resolver.zona = null
	if config.zona != "":
		resolver.zona = Zona.new()
		resolver.zona.montar(cat.item(config.zona), arena.mapa.size_m, rng.randi())
		add_child(resolver.zona)


## Inícios espalhados: pula pontos por igual e sorteia o deslocamento.
func _pontos_de_inicio(n: int, rng: RandomNumberGenerator) -> Array:
	var todos := arena.inicios()
	if n <= 2 and todos.size() == 2:
		return todos
	var ini := rng.randi() % todos.size()
	var r := []
	for i in n:
		r.append(todos[(ini + int(i * float(todos.size()) / n)) % todos.size()])
	return r


const LENTA_S := 0.9  ## duração real da câmera lenta


func _physics_process(delta: float) -> void:
	if terminou or resolver.participantes.is_empty():
		return
	duracao += delta
	if percepcao_jogador and is_instance_valid(jogador) and jogador.estado.vivo() and duracao >= _prox_percepcao:
		_prox_percepcao = duracao + 0.2
		percepcao_jogador.atualizar()


func _ao_eliminar(quem: Combatente, por: Combatente) -> void:
	placar[quem.estado.uid].tempo = duracao
	placar[quem.estado.uid].posicao = vivos().size() + 1
	if por and por != quem:
		placar[por.estado.uid].eliminacoes += 1
	if resolver.participantes.size() > 2:
		aviso.emit("%s eliminou %s" % [por.estado.nome, quem.estado.nome] if por else "%s ficou fora da zona" % quem.estado.nome)


func _ao_cairem(lista: Array) -> void:
	if terminou:
		return
	var restam := vivos()
	if restam.size() > 1:
		if jogador and lista.has(jogador) and espectador:
			espectador.alvo = null
			get_tree().create_timer(1.6).timeout.connect(func(): if not terminou and is_instance_valid(jogador) and not jogador.estado.vivo(): espectador.ativar())
		return
	terminou = true
	vencedor = restam[0] if restam.size() == 1 else null
	for c in resolver.participantes:
		c.controles_ativos = false
		if c.estado.vivo():
			placar[c.estado.uid].tempo = duracao
			placar[c.estado.uid].posicao = 1
	if vencedor and vencedor.visual:
		vencedor.visual.comemorar()
	rodada_terminada.emit(vencedor)
	if jogador and not em_ciclo and DisplayServer.get_name() != "headless":
		# Golpe final em câmera lenta.
		Engine.time_scale = 0.22
		get_tree().create_timer(LENTA_S, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
	if em_ciclo:
		await get_tree().create_timer(2.0).timeout
		iniciar_rodada()


func _ao_impactar(a: Combatente, b: Combatente, dano: int, _guardado: bool) -> void:
	if a and placar.has(a.estado.uid):
		placar[a.estado.uid].dano += dano
	if is_instance_valid(jogador) and (a == jogador or b == jogador) and jogador.controlador is PlayerInput:
		jogador.controlador.tremer(dano / 60.0 * (1.0 if b == jogador else 0.55))


## Enter reinicia o duelo a qualquer momento; nos outros modos só depois de cair ou acabar.
func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("reiniciar"):
		if config.modo == "duelo" or terminou or (jogador and not jogador.estado.vivo()):
			iniciar_rodada()
