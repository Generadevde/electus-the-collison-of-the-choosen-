class_name MatchController
extends Node
## Cria os participantes, decide o resultado e reinicia. Não contém regra de combate.

signal rodada_iniciada(numero: int)
signal rodada_terminada(vencedor: Combatente)   ## null = empate
signal aviso(texto: String)
signal onda_iniciada(numero: int)
signal pedir_inicio                              ## modo Livre: alguém precisa chamar comecar_em(ponto)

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
var _distribuidor: Inicios
var _centro := Vector2.ZERO
var placar := {}               ## uid -> {nome, eliminacoes, dano, tempo, posicao}
var duracao := 0.0
var _prox_percepcao := 0.0
var _escolhido := Vector2.INF
var _id := ""                  ## identifica a partida no perfil: a recompensa vale uma vez só
var _eu: Combatente            ## corpo original do jogador, mesmo que depois assuma um bot
var _acum := {"eliminacoes": 0, "dano": 0, "tempo": 0.0}
var _armas_do_jogador := {}    ## arma -> eliminações
var marcas := []               ## pontos fixos no minimapa: [{pos, nome, cor}]
var titulo := ""               ## texto do topo, quando o modo tem um
var ao_sair := Callable()      ## chamado antes de voltar ao menu
var relato := PackedStringArray()  ## o que a luta mudou na jornada
var recompensa := {}           ## o que o perfil ganhou nesta partida
var tema: Tema
var fichas := {}               ## uid -> registro do personagem criado, quando há
var lado_de := {}              ## uid -> equipe, ou o próprio índice quando é cada um por si
var pontos := {}               ## lado -> eliminações válidas
var serie := {}                ## lado -> rodadas vencidas
var lado_vencedor := -1
var fim_da_serie := true
var _voltam := {}              ## Combatente -> instante do retorno
var _nova_serie := true
var onda := 0                  ## onda atual, a partir de 1 (0 = antes da primeira)
var _prox_onda := -1.0         ## instante da próxima onda; -1 = há luta
var _rng_ondas := RandomNumberGenerator.new()
var _assumido: BotBrain        ## IA guardada enquanto o jogador controla o corpo dela

## Quem aparece no duelo: [medieval, futurista] -> [primeiro, adversário].
const DUELISTAS := {false: ["cavaleiro", "aventureiro"], true: ["androide", "lutador"]}
const CORES_EQUIPE := [Color(0.30, 0.62, 1.0), Color(1.0, 0.36, 0.28), Color(1.0, 0.80, 0.25), Color(0.45, 0.88, 0.40)]
const NOMES_EQUIPE := ["Azul", "Vermelha", "Amarela", "Verde"]


func montar(a: Arena, c: Node3D, r: CombatResolver, cfg := {}) -> void:
	arena = a
	combatentes = c
	resolver = r
	resolver.relevo = a.relevo
	resolver.clima = a.clima
	resolver.objetos = a.objetos
	config = Sessao.PADRAO.duplicate()
	config.merge(cfg, true)
	tema = Tema.da_partida(Dados.catalogo, config)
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


## Modo Livre: começa com o jogador no ponto escolhido.
func comecar_em(p: Vector2) -> void:
	_escolhido = p
	iniciar_rodada(_nova_serie)


func lado(c: Combatente) -> int:
	return lado_de.get(c.estado.uid, -1)


func venceu(c: Combatente) -> bool:
	return is_instance_valid(c) and lado_vencedor >= 0 and lado(c) == lado_vencedor


func nome_lado(l: int) -> String:
	if tem_ondas():
		return ["O grupo", "A horda"][l] if l >= 0 else ""
	if config.equipes > 0:
		return "Equipe " + NOMES_EQUIPE[l]
	return resolver.participantes[l].estado.nome if l >= 0 and l < resolver.participantes.size() else ""


func tem_ondas() -> bool:
	return not config.ondas.is_empty()


func iniciar_rodada(nova_serie := true) -> void:
	_nova_serie = nova_serie
	if config.inicio == "livre" and not so_bots and _escolhido == Vector2.INF:
		pedir_inicio.emit()
		return
	if nova_serie:
		registrar()
		_id = "%d_%d" % [int(Time.get_unix_time_from_system()), randi()]
		_acum = {"eliminacoes": 0, "dano": 0, "tempo": 0.0}
		recompensa = {}
		serie.clear()
		if config.rodadas > 0:
			rodada = 0
	rodada += 1
	lado_de.clear()
	fichas.clear()
	pontos.clear()
	_voltam.clear()
	onda = 0
	_prox_onda = 3.0 if tem_ondas() else -1.0
	_assumido = null
	lado_vencedor = -1
	fim_da_serie = false
	terminou = false
	vencedor = null
	jogador = null
	percepcao_jogador = null
	duracao = 0.0
	placar.clear()
	resolver.limpar()
	arena.objetos.restaurar()
	if espectador:
		espectador.desativar()
	for c in combatentes.get_children():
		combatentes.remove_child(c)
		c.queue_free()
	var cat: Catalogo = Dados.catalogo
	var rng := RandomNumberGenerator.new()
	rng.seed = (int(config.semente) if int(config.semente) != 0 else randi()) + rodada * 7919
	_rng_ondas.seed = rng.seed + 31
	_distribuidor = Inicios.criar(cat, arena.mapa, rng)
	_preparar_itens_e_zona(cat, rng)
	var ator := cat.ator(config.ator)
	var n := int(config.participantes)
	var inicio := _pontos_de_inicio(n, rng)
	var elenco := tema.personagens
	var nomes := NOMES.duplicate()
	var duelo: bool = config.modo == "duelo"
	for i in n:
		var ficha := _ficha(i)
		var est := EstadoCombate.new(_base(ficha, ator), cat)
		fichas[est.uid] = ficha
		_armar(est)
		if config.regime == "livre" and not ficha.get("gear", []).is_empty():
			est.vestir(ficha.gear)
		elif i == 0 and not so_bots and not config.traje.is_empty():
			est.vestir(config.traje)
		if i == 0 and config.mundo:
			est.vida = clampi(roundi(config.vida * est.vida_max / 100.0), 1, est.vida_max)
			for k in config.utils.size():
				est.utils[k] = {"uid": 0, "ref": config.utils[k][0], "qtd": config.utils[k][1], "reg": cat.item(config.utils[k][0])}
		if config.equipes > 0:
			est.equipe = i % int(config.equipes) if not tem_ondas() else 0
		lado_de[est.uid] = est.equipe if est.equipe >= 0 else i
		pontos[lado_de[est.uid]] = 0
		if config.magias:
			var lista: Array = ficha.get("spells", [])
			if i == 0 and not config.magias_do_jogador.is_empty():
				lista = config.magias_do_jogador
			lista = lista.map(func(m): return cat.item(m)).filter(func(m): return config.regime == "livre" or m.get("balance", "") != "livre")
			est.equipar_magias(lista if not lista.is_empty() else cat.do_jogador("spells") if i == 0 and not so_bots else _sortear_magias(cat, rng))
		var c := Combatente.new()
		var humano := i == 0 and not so_bots
		c.name = "Jogador" if i == 0 else ("Bot" if i == 1 else "Bot%d" % i)
		var modelo: String = config.modelo if i == 0 and not so_bots else (DUELISTAS[tema.pele == "futurista"][i % 2] if duelo else elenco[rng.randi() % elenco.size()])
		modelo = ficha.get("model", modelo)
		c.cores = ficha.get("colors", {})
		if ficha.is_empty() and i > 0 and modelo in Aparencia.REALISTAS:
			c.cores = {"cloth": CORES_EQUIPE[est.equipe].darkened(0.25).to_html(false) if est.equipe >= 0 else Aparencia.TECIDOS[i % Aparencia.TECIDOS.size()]}
		c.configurar(est, modelo)
		combatentes.add_child(c)
		c.global_position = inicio[i]
		c.meio_mapa = arena.mapa.size_m / 2.0 - 1.5
		est.planando = config.inicio == "queda"
		c.olhar_para((inicio[1 - i] if n == 2 else Vector3.ZERO) - inicio[i])
		resolver.registrar(c)
		if humano:
			est.nome = "Você"
			jogador = c
			_eu = c
			var pi := PlayerInput.new()
			pi.montar(c)
			c.controlador = pi
			percepcao_jogador = Percepcao.new(c, resolver, 4.0)
			c.percepcao = percepcao_jogador
			c.atingido.connect(func(_d, _g, por): if percepcao_jogador: percepcao_jogador.avisar(por))
		else:
			est.nome = modelo.capitalize() if duelo else nomes.pop_at(rng.randi() % nomes.size()) if not nomes.is_empty() else "Bot %d" % i
			if duelo and not config.mundo:
				# Espada nas rodadas ímpares, martelo nas pares, antes de liberar o controle.
				est.trocar_arma((rodada + 1) % 2)
			if not ficha.is_empty():
				est.nome = ficha.name
			var bot := BotBrain.new()
			var perfis := cat.lista("bot_profiles").filter(func(x): return x.get("support", 0) == 0)
			# Cada equipe tem um suporte, se houver três ou mais nela.
			var lados := 1 if tem_ondas() else int(config.equipes)
			if est.equipe >= 0 and n / lados >= 3 and i / lados == 1:
				perfis = cat.lista("bot_profiles").filter(func(x): return x.get("support", 0) > 0)
			if ficha.has("profile"):
				perfis = [cat.item(ficha.profile)]
			bot.montar(c, resolver, rng.randi(), cat.item(config.dificuldade), {} if duelo else perfis[rng.randi() % perfis.size()], [] if duelo else arena.mapa.areas)
			bot.arma_fixa = duelo
			c.controlador = bot
			c.percepcao = bot.percepcao
		if est.equipe >= 0 and c.visual:
			c.visual.marcar_equipe(CORES_EQUIPE[est.equipe], i > 0 and is_instance_valid(jogador) and jogador.estado.equipe == est.equipe)
		placar[est.uid] = {"uid": est.uid, "nome": est.nome, "eliminacoes": 0, "quedas": 0, "dano": 0, "tempo": 0.0, "posicao": 0, "equipe": est.equipe}
	if espectador and jogador == null:
		espectador.ativar()
	_escolhido = Vector2.INF
	rodada_iniciada.emit(rodada)


## Personagem do participante i: o escolhido pelo jogador ou os criados que entram como bots.
func _ficha(i: int) -> Dictionary:
	if i == 0 and not so_bots:
		return Dados.catalogo.item(config.personagem) if config.personagem != "" else {}
	var k := i if so_bots else i - 1
	return Dados.catalogo.item(config.elenco[k]) if k < config.elenco.size() else {}


## No regime equilibrado, ficha livre entra só com a aparência: os atributos são os do modo.
func _base(ficha: Dictionary, ator: Dictionary) -> Dictionary:
	if ficha.is_empty() or (config.regime == "equilibrado" and ficha.get("sheet", "livre") == "livre"):
		return ator
	var b := ator.duplicate()
	for k in ["hp", "speed_mps", "armor", "armor_max"]:
		b[k] = ficha[k]
	return b


## Armas com que se começa e se volta: as do modo ou, sem elas, as do ator.
func _armar(est: EstadoCombate) -> void:
	var cat: Catalogo = Dados.catalogo
	var lista: Array = config.armas if not config.armas.is_empty() else cat.ator(config.ator).weapons
	# Personagem criado leva as próprias armas, se o modo dá arma inicial. Ninguém começa armado onde o modo é de saque.
	var minhas: Array = fichas.get(est.uid, {}).get("weapons", [])
	if not lista.is_empty() and not minhas.is_empty() and config.modo != "treino":
		minhas = minhas.filter(func(w): return config.regime == "livre" or cat.arma(w).get("balance") != "livre")
		lista = minhas if not minhas.is_empty() else lista
	for k in 2:
		est.armas[k] = cat.arma(lista[k] if config.mundo else tema.arma(lista[k])) if k < lista.size() else {}
		est.armas_uid[k] = 0
	est.espaco = 0


func _preparar_itens_e_zona(cat: Catalogo, rng: RandomNumberGenerator) -> void:
	if resolver.loot:
		resolver.loot.limpar()
	if config.loot:
		if resolver.loot == null:
			resolver.loot = Loot.new()
			resolver.loot.catalogo = cat
			add_child(resolver.loot)
		resolver.loot.tema = tema
		resolver.loot.permitidos = config.itens
		resolver.loot.some_inicial = config.retorno > 0.0
		resolver.loot.distribuir(arena.mapa, rng)
		if config.inicio == "centralizado":
			var n := int(config.participantes)
			_centro = _distribuidor.centro_aberto(_distribuidor.raio_centralizado(n))
			var extra := arena.mapa.duplicate()
			extra.loot_points = _distribuidor.equipamento(n, _centro)
			resolver.loot.distribuir(extra, rng)
	if resolver.zona:
		resolver.zona.queue_free()
		resolver.zona = null
	if config.zona != "":
		resolver.zona = Zona.new()
		# Um mapa pode ter fases próprias para o tamanho dele no lugar da zona padrão.
		var z: String = arena.mapa.get("zone", config.zona) if config.zona == "zone.padrao" else config.zona
		resolver.zona.montar(cat.item(z), arena.mapa.size_m, rng.randi())
		add_child(resolver.zona)


func _pontos_de_inicio(n: int, _rng: RandomNumberGenerator) -> Array:
	var xz := []
	match config.inicio:
		"aleatorio":
			xz = _distribuidor.aleatorio(n)
		"equipes" when config.equipes > 0:
			xz = _distribuidor.equipes(range(n).map(func(i): return i % int(config.equipes) if not tem_ondas() else 0))
		"equipes":
			xz = _distribuidor.aleatorio(n)
		"livre":
			if _escolhido == Vector2.INF:
				xz = _distribuidor.aleatorio(n)
			else:
				xz = [_escolhido] + _distribuidor.aleatorio(n - 1, [_escolhido])
		"centralizado":
			xz = _distribuidor.centralizado(n, _centro)
		"queda":
			# Grupo solto no céu, perto do meio; cada um plana para onde quiser.
			for i in n:
				xz.append(Vector2.from_angle(i * 2.4) * (3.0 + 3.0 * sqrt(i)))
		_:
			xz = _distribuidor.predefinido(n)
	var alto: float = Dados.catalogo.dados.combat.drop_height_m if config.inicio == "queda" else 0.0
	return xz.map(func(p): return Vector3(p.x, arena.altura(p) + alto, p.y))


const PAUSA_DANO := 30           ## dano a partir do qual o golpe segura o jogo por um instante
const LENTA_S := 0.9  ## duração real da câmera lenta


func _physics_process(delta: float) -> void:
	if terminou or resolver.participantes.is_empty():
		return
	duracao += delta
	for c in _voltam.keys():
		if duracao >= _voltam[c]:
			_voltam.erase(c)
			_devolver_ao_jogo(c)
	if _prox_onda >= 0.0 and duracao >= _prox_onda:
		_comecar_onda()
	if config.tempo > 0.0 and duracao >= config.tempo:
		_terminar(_lado_na_frente())
		return
	if percepcao_jogador and is_instance_valid(jogador) and jogador.estado.vivo() and duracao >= _prox_percepcao:
		_prox_percepcao = duracao + 0.2
		percepcao_jogador.atualizar()


## Aliados caídos voltam, quem está de pé se recupera e os adversários entram longe do grupo.
func _comecar_onda() -> void:
	_prox_onda = -1.0
	onda += 1
	var o: Dictionary = config.ondas
	for c in resolver.participantes.duplicate():
		if lado(c) == 1:
			# O corpo só é apagado no fim da rodada: outros ainda podem se lembrar dele.
			resolver.participantes.erase(c)
			c.visible = false
			c.process_mode = Node.PROCESS_MODE_DISABLED
		elif onda > 1 and not c.estado.vivo():
			_devolver_ao_jogo(c)
			if c == jogador and espectador:
				espectador.desativar()
		elif onda > 1:
			c.estado.curar(o.heal)
			c.estado.protecao = mini(c.estado.protecao + int(o.armor), c.estado.protecao_max)
			Efeitos.cura(c, true)
	var cat: Catalogo = Dados.catalogo
	var mais: float = 1.0 + o.per_ally * (int(config.participantes) - 1)
	var cheios := []
	var grupo := vivos().map(func(c): return Vector2(c.global_position.x, c.global_position.z))
	for g in o.list[onda - 1]:
		# Grupos crescem em número com os aliados; quem vem sozinho cresce em vida.
		for k in int(round(g.count * mais)) if g.count > 1 else 1:
			var ator := cat.ator(g.actor).duplicate()
			if g.count == 1:
				ator.hp = int(ator.hp * mais)
			var p := _distribuidor.retorno(grupo, [], func(q): return cheios.all(func(x): return x.distance_to(q) > 2.2))
			cheios.append(p)
			entrar_inimigo(ator, p)
	onda_iniciada.emit(onda)
	aviso.emit("Onda %d de %d" % [onda, o.list.size()] if o.list.size() > 1 else "O chefe chegou")


## Três magias para um bot: uma para ferir de longe, uma de perto ou de área e uma livre.
func _sortear_magias(cat: Catalogo, rng: RandomNumberGenerator) -> Array:
	var todas := cat.do_jogador("spells").filter(func(m): return config.regime == "livre" or m.get("balance", "") != "livre")
	var r := []
	for ops in [["projectile", "beam", "rain"], ["cone", "pulse", "zone", "trap"], []]:
		var l := todas.filter(func(m): return not r.has(m) and (ops.is_empty() or m.operation in ops))
		if not l.is_empty():
			r.append(l[rng.randi() % l.size()])
	return r


## Adversário novo no meio da partida. Com `lugar`, ele vive ali e só persegue quem percebe.
func entrar_inimigo(ator: Dictionary, p: Vector2, lugar := {}) -> Combatente:
	var cat: Catalogo = Dados.catalogo
	var est := EstadoCombate.new(ator, cat)
	est.equipe = 1
	lado_de[est.uid] = 1
	if not ator.spells.is_empty():
		est.equipar_magias(ator.spells.map(func(m): return cat.item(m)))
	var c := Combatente.new()
	c.name = "Inimigo%d" % est.uid
	c.cores = ator.get("colors", {})
	c.configurar(est, ator.get("model", "esqueleto"))
	combatentes.add_child(c)
	c.global_position = Vector3(p.x, arena.altura(p), p.y)
	c.meio_mapa = arena.mapa.size_m / 2.0 - 1.5
	c.olhar_para(-c.global_position)
	resolver.registrar(c)
	var dif := cat.item(config.dificuldade if config.dificuldade != "" else "difficulty.normal").duplicate()
	dif.guard_chance *= ator.get("guard", 1.0)
	var perfil := cat.item(ator.profile).duplicate() if ator.has("profile") else {}
	perfil.merge({"retreat_hp": 0.0, "engage_m": 200.0, "pursue": 1.0, "loot_m": 0.0}, true)
	if not lugar.is_empty():
		perfil.merge({"engage_m": 24.0, "pursue": 0.5}, true)
	var bot := BotBrain.new()
	bot.montar(c, resolver, _rng_ondas.randi(), dif, perfil, arena.mapa.areas if lugar.is_empty() else [lugar])
	bot.cacador = lugar.is_empty()
	c.controlador = bot
	c.percepcao = bot.percepcao
	if c.visual:
		c.visual.surgir()
	return c


## Adversário grande em jogo, para a barra do topo.
func chefe() -> Combatente:
	for c in resolver.participantes:
		if c.estado.firme and c.estado.vivo():
			return c
	return null


## Segundos até a próxima onda, ou -1 durante a luta.
func proxima_onda_em() -> float:
	return maxf(_prox_onda - duracao, 0.0) if _prox_onda >= 0.0 else -1.0


## Quem caiu volta no mesmo corpo, longe dos adversários, com as armas iniciais.
func _devolver_ao_jogo(c: Combatente) -> void:
	var xz := func(x): return Vector2(x.global_position.x, x.global_position.z)
	var inimigos := vivos().filter(func(o): return lado(o) != lado(c)).map(xz)
	var aliados := vivos().filter(func(o): return lado(o) == lado(c)).map(xz)
	var z := resolver.zona
	var p := _distribuidor.retorno(inimigos, aliados, func(q): return z == null or not z.fora(Vector3(q.x, 0, q.y), 3.0))
	_armar(c.estado)
	c.estado.protecao = mini(int(_base(fichas.get(c.estado.uid, {}), Dados.catalogo.ator(config.ator)).armor) + int(c.estado.traje.get("prot", 0.0)), maxi(c.estado.protecao_max, 100))
	c.reviver(Vector3(p.x, arena.altura(p), p.y))
	c.olhar_para(-c.global_position)
	if c.controlador is BotBrain:
		c.controlador.reiniciar()
	elif c.controlador is PlayerInput:
		c.controlador.yaw = c.rotation.y


## Segundos até `c` voltar, ou -1.
func volta_em(c: Combatente) -> float:
	return maxf(_voltam[c] - duracao, 0.0) if _voltam.has(c) else -1.0


func _ao_eliminar(quem: Combatente, por: Combatente) -> void:
	if placar.has(quem.estado.uid):
		var q: Dictionary = placar[quem.estado.uid]
		q.tempo = duracao
		q.quedas += 1
		q.posicao = vivos().size() + 1
	if por and por != quem and placar.has(por.estado.uid):
		placar[por.estado.uid].eliminacoes += 1
		if por == _eu:
			var a: String = por.estado.arma_atual().name
			_armas_do_jogador[a] = _armas_do_jogador.get(a, 0) + 1
		pontos[lado(por)] = pontos.get(lado(por), 0) + 1
	if resolver.participantes.size() > 2 and not (tem_ondas() and lado(quem) == 1):
		aviso.emit("%s eliminou %s" % [por.estado.nome, quem.estado.nome] if por else "%s ficou fora da zona" % quem.estado.nome)


func _ao_cairem(lista: Array) -> void:
	if terminou or config.modo in ["treino", "regiao"]:
		return
	if config.vitoria == "score" and config.pontos > 0 and pontos.values().max() >= config.pontos:
		_terminar(_lado_na_frente())
		return
	if tem_ondas():
		var restam := [0, 0]
		for c in vivos():
			restam[lado(c)] += 1
		if restam[1] == 0 and _prox_onda < 0.0 and onda > 0:
			if onda >= config.ondas.list.size():
				_terminar(0 if restam[0] > 0 else -1)
				return
			if restam[0] > 0:
				_prox_onda = duracao + config.ondas.pause_s
		if restam[0] == 0:
			_terminar(1)
		elif jogador and lista.has(jogador):
			_assistir_em_breve()
		return
	if config.retorno > 0.0:
		for c in lista:
			_voltam[c] = duracao + config.retorno
		return
	var restam := {}
	for c in vivos():
		restam[lado(c)] = true
	if restam.size() > 1:
		if jogador and lista.has(jogador) and espectador:
			_assistir_em_breve()
		return
	_terminar(restam.keys()[0] if restam.size() == 1 else -1)


func _assistir_em_breve() -> void:
	if espectador == null:
		return
	espectador.alvo = null
	get_tree().create_timer(1.6).timeout.connect(func(): if not terminou and is_instance_valid(jogador) and not jogador.estado.vivo(): espectador.ativar())


## Lado com mais pontos ou, no último de pé, com mais gente viva e mais vida. Igualdade = empate (-1).
func _lado_na_frente() -> int:
	if tem_ondas():
		return 1  # o tempo acabou sem vencer todas as ondas
	var nota := {}
	for l in pontos:
		nota[l] = pontos[l] if config.vitoria == "score" else 0
	if config.vitoria == "last":
		for c in vivos():
			nota[lado(c)] += 100000 + c.estado.vida + c.estado.protecao
	var maior: int = nota.values().max()
	var na_frente := nota.keys().filter(func(l): return nota[l] == maior)
	return na_frente[0] if na_frente.size() == 1 else -1


func _terminar(l: int) -> void:
	terminou = true
	lado_vencedor = l
	vencedor = null
	for c in resolver.participantes:
		c.controles_ativos = false
		if c.estado.vivo() and placar.has(c.estado.uid):
			placar[c.estado.uid].tempo = duracao
			placar[c.estado.uid].posicao = 1
		if lado(c) == l:
			if vencedor == null or placar.has(c.estado.uid) and placar[c.estado.uid].eliminacoes > placar[vencedor.estado.uid].eliminacoes:
				vencedor = c
			if c.estado.vivo() and c.visual:
				c.visual.comemorar()
	_classificar()
	if l >= 0:
		serie[l] = serie.get(l, 0) + 1
	fim_da_serie = config.rodadas <= 0 or serie.get(l, 0) >= config.rodadas
	if fim_da_serie:
		registrar()
		if config.mundo and is_instance_valid(_eu):
			var sobra := {}
			for x in config.utils:
				sobra[x[0]] = 0
			for u in _eu.estado.utils:
				if not u.is_empty():
					sobra[u.ref] = u.qtd
			relato = Jornada.concluir(venceu(_eu), _eu.estado.vida_pct(), sobra)
	elif is_instance_valid(_eu):
		for k in _acum:
			_acum[k] += placar[_eu.estado.uid][k]
	rodada_terminada.emit(vencedor)
	if jogador and not em_ciclo and DisplayServer.get_name() != "headless":
		# Golpe final em câmera lenta.
		Engine.time_scale = 0.22
		get_tree().create_timer(LENTA_S, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
	if em_ciclo or not fim_da_serie:
		var r := rodada
		await get_tree().create_timer(2.0 if em_ciclo else 3.5).timeout
		if terminou and rodada == r:
			iniciar_rodada(fim_da_serie)


## Guarda no perfil uma partida concluída ou em que o jogador já caiu. Abandono em pé não conta.
func registrar() -> void:
	if _id == "" or so_bots or em_ciclo or config.modo in ["treino", "regiao"] or not is_instance_valid(_eu) or not placar.has(_eu.estado.uid):
		return
	if not terminou and (_eu.estado.vivo() or config.retorno > 0.0):
		return
	var p: Dictionary = placar[_eu.estado.uid]
	recompensa = Perfil.registrar({"id": _id, "modo": config.get("nome_modo", "Duelo" if config.modo == "duelo" else "Battle Royale"), "mapa": arena.mapa.name, "tema": tema.id,
		"venceu": terminou and venceu(_eu), "empate": terminou and lado_vencedor < 0, "posicao": int(p.posicao), "participantes": int(config.participantes),
		"eliminacoes": int(p.eliminacoes + _acum.eliminacoes), "dano": int(p.dano + _acum.dano), "tempo": float(p.tempo + _acum.tempo),
		"armas": _armas_do_jogador, "personagem": config.personagem, "personagem_nome": fichas.get(_eu.estado.uid, {}).get("name", "")}, Dados.catalogo.dados.progression)
	if config.salao:
		relato = Jornada.concluir_salao(terminou and venceu(_eu), int(p.posicao), int(p.eliminacoes + _acum.eliminacoes))
	_id = ""
	_armas_do_jogador = {}


## Posições finais quando não vale a ordem de queda: pontos, ou a equipe vencedora primeiro.
func _classificar() -> void:
	if config.vitoria != "score" and config.equipes == 0:
		return
	var l := placar.values()
	l.sort_custom(func(a, b):
		var va: bool = lado_de[a.uid] == lado_vencedor
		var vb: bool = lado_de[b.uid] == lado_vencedor
		if config.equipes > 0 and va != vb:
			return va
		return a.eliminacoes > b.eliminacoes if a.eliminacoes != b.eliminacoes else a.dano > b.dano)
	for i in l.size():
		l[i].posicao = i + 1


## Pontos de interesse do modo, para o minimapa: [{pos, nome}].
func objetivos() -> Array:
	var r := marcas.duplicate()
	if config.inicio == "centralizado" and config.loot and duracao < 60.0:
		r.append({"pos": _centro, "nome": "Equipamento"})
	var z := resolver.zona
	var c := em_foco()
	if z and c and not z.terminou() and z.fora_do_alvo(c.global_position):
		r.append({"pos": z.centro_alvo, "nome": "Zona segura"})
	return r


## O jogador passa a controlar um bot. A IA fica guardada como está.
func assumir(c: Combatente) -> bool:
	if not config.assumir or terminou or not is_instance_valid(c) or not c.estado.vivo() or not c.controlador is BotBrain:
		return false
	_assumido = c.controlador
	var pi := PlayerInput.new()
	pi.montar(c)
	c.controlador = pi
	jogador = c
	percepcao_jogador = _assumido.percepcao
	if espectador:
		espectador.desativar()
	return true


## Devolve o corpo à IA, que continua de onde está.
func devolver() -> bool:
	if _assumido == null or not is_instance_valid(jogador) or not jogador.estado.vivo():
		return false
	var c := jogador
	c.controlador.queue_free()
	c.controlador = _assumido
	_assumido = null
	jogador = null
	percepcao_jogador = null
	if espectador:
		espectador.alvo = c
		espectador.ativar()
	return true


func _ao_impactar(a: Combatente, b: Combatente, dano: int, _guardado: bool) -> void:
	if a and placar.has(a.estado.uid):
		placar[a.estado.uid].dano += dano
	if is_instance_valid(jogador) and (a == jogador or b == jogador) and jogador.controlador is PlayerInput:
		jogador.controlador.tremer(dano / 60.0 * (1.0 if b == jogador else 0.55))
		# Golpe pesado dado ou levado por quem joga: o jogo segura um instante, para o peso aparecer.
		if dano >= PAUSA_DANO and Engine.time_scale == 1.0 and DisplayServer.get_name() != "headless":
			Engine.time_scale = 0.06
			get_tree().create_timer(minf(0.045 + dano * 0.0007, 0.1), true, false, true).timeout.connect(func():
				if Engine.time_scale == 0.06:
					Engine.time_scale = 1.0)


## Enter reinicia o duelo a qualquer momento; nos outros modos só depois de cair ou acabar.
func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("assumir"):
		if espectador and espectador.ativa:
			assumir(espectador.alvo)
		else:
			devolver()
	if ev.is_action_pressed("reiniciar") and config.modo != "regiao" and not (config.mundo and (fim_da_serie or not terminou)):
		if config.modo == "duelo" or terminou or (jogador and not jogador.estado.vivo()):
			iniciar_rodada(not terminou or fim_da_serie)
