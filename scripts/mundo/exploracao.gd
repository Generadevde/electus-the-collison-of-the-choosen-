class_name Exploracao
extends Node
## A região por dentro: pessoas com quem falar, saídas para as vizinhas, rivais e saqueadores.
## Roda sobre uma partida comum de modo "regiao"; as lojas são as mesmas janelas do mapa do mundo.

const ALCANCE := 3.2
const GENTE := {"mercado": ["Mercado", "aventureiro"], "laboratorio": ["Escola de magia", "feiticeira"], "ferreiro": ["Ferreiro", "lutador"], "taverna": ["Taverna", "exploradora"], "salao": ["Salão de partidas", "cavaleiro"],
	"missoes": ["Quadro de missões", "cavaleiro"], "estadio": ["Torneio", "cavaleiro"], "acampamento": ["Descansar", "exploradora"], "covil": ["Guardião", "guardiao"]}

var partida: MatchController
var hud: Hud
var pontos := []             ## [{nome, pos, acao, cor, quem}]
var grupos := []             ## [[Combatente, ...], ...]
var _dados: Dictionary
var _ui: Control
var _dica: PanelContainer
var _dica_txt: Label
var _mundo: Control
var _saindo := false


func montar(p: MatchController, h: Hud) -> void:
	partida = p
	hud = h
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dados = Jornada.regiao(Jornada.d.pos)
	p.rodada_iniciada.connect(_ao_iniciar)
	p.resolver.caidos.connect(_ao_cairem)
	p.ao_sair = _ao_sair
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = Estilo.tema()
	h.add_child(_ui)
	_dica_txt = Estilo.rotulo("", 22)
	_dica = Estilo.painel([_dica_txt])
	_dica.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 190)
	_dica.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dica.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dica.visible = false
	_ui.add_child(_dica)
	_mundo = load("res://scenes/Mundo.tscn").instantiate()
	_mundo.embutido = true
	_mundo.fechou.connect(_fechar)
	_mundo.visible = false
	_ui.add_child(_mundo)


func _eu() -> Combatente:
	return partida.jogador


func _chao(x: float, z: float) -> Vector3:
	return Vector3(x, partida.arena.altura(Vector2(x, z)), z)


func _ao_iniciar(_n: int) -> void:
	var d := Jornada.d
	for c in partida.resolver.participantes:
		c.estado.equipe = 0
		partida.lado_de[c.estado.uid] = 0
	# Chega pela porta de onde veio, volta para onde estava ou começa no meio.
	var ini: Array = _dados.map.spawns[0]
	for i in _dados.gates.size():
		if not d.get("entrada", []).is_empty() and Jornada.chave(_dados.gates[i].to) == Jornada.chave(d.entrada):
			ini = _dados.map.spawns[i + 1]
	if not d.get("onde", []).is_empty():
		ini = d.onde
	var ps := partida.resolver.participantes
	for i in ps.size():
		var q: Vector2 = Vector2(ini[0], ini[1]) if i == 0 else partida._distribuidor.livre_perto(Vector2(ini[0], ini[1]) + Vector2(1.6, 1.6))
		ps[i].global_position = _chao(q.x, q.y) + Vector3.UP * 0.05
		ps[i].olhar_para(-ps[i].global_position if q.length() > 3.0 else Vector3.FORWARD)
	if _eu():
		_eu().controlador.yaw = _eu().rotation.y
		_eu().estado.nome = d.nome
	_povoar()
	if d.evento.get("tipo", "") == "emboscada":
		_emboscada()
	elif not d.evento.is_empty():
		_abrir.call_deferred(_mundo._evento)
	_escrever_titulo()


func _escrever_titulo() -> void:
	var d := Jornada.d
	partida.titulo = "%s  ·  dia %d  ·  %d moedas" % [Jornada.aqui().name, d.dia, d.moedas]


# --- Gente e lugares ---

func _povoar() -> void:
	var n := 0
	for q in _dados.points:
		n += 1
		if q.kind == "bando":
			if not Jornada.limpo(Jornada.d.pos):
				_bando(q)
			continue
		if q.kind == "morador":
			var m := _pessoa("", Dados.catalogo.item(Jornada.tema()).characters[n % 3], q.pos, q.face, "", {"cloth": Aparencia.TECIDOS[(n + int(Jornada.aqui().pos[1])) % Aparencia.TECIDOS.size()]})
			_ponto("", _chao(q.pos[0], q.pos[1]), _conversar, Color.WHITE, m)
			continue
		var g: Array = GENTE[q.kind]
		var nome: String = g[0] if q.kind != "covil" else Jornada.regras().boss.names[Jornada.aqui().biome]
		var acao: Callable = {"mercado": _mundo.mercado, "laboratorio": _mundo.escola, "ferreiro": _mundo.ferreiro, "taverna": _mundo.taverna, "missoes": _mundo.missoes, "salao": _mundo.salao, "estadio": _mundo.estadio}.get(q.kind, Callable())
		if q.kind == "acampamento":
			acao = _mundo.acampamento
		elif q.kind == "covil":
			acao = _mundo.covil
		var gente: Array = Dados.catalogo.item(Jornada.tema()).characters
		var corpo: String = g[1] if q.kind == "covil" or g[1] in gente else gente[n % gente.size()]
		if q.kind == "covil":
			corpo = Dados.catalogo.ator(Jornada.inimigo("guardiao")).model
		var c := _pessoa(nome, corpo, q.pos, q.face, "", {"cloth": Aparencia.TECIDOS[n % Aparencia.TECIDOS.size()]} if corpo in Aparencia.REALISTAS else {}, q.kind == "covil")
		_ponto(nome, _chao(q.pos[0], q.pos[1]), _abrir.bind(acao), Color(1, 0.88, 0.55) if q.kind != "covil" else Color(1, 0.5, 0.4), c)
	var livres: Array = _dados.points.filter(func(q): return not q.kind in ["bando", "covil", "morador"])
	for r in Jornada.rivais_em(Jornada.d.pos):
		# O rival fica perto de alguém, ou no meio da região.
		var perto: Array = livres[absi(hash(r.id)) % livres.size()].pos if not livres.is_empty() else _dados.map.spawns[0]
		var p: Vector2 = partida._distribuidor.livre_perto(Vector2(perto[0], perto[1]) * 0.8 + Vector2(1.5, 2.5), pontos.map(func(x): return Vector2(x.pos.x, x.pos.z)), 3.5)
		var c := _pessoa(r.name, r.model, [p.x, p.y], 0.0, r.weapon, {})
		_ponto(r.name, _chao(p.x, p.y), _abrir.bind(_mundo.encontro.bind(r)), Color(Magia.achar(Dados.catalogo.dados.magic, "elements", r.recipes[0].element).color).lightened(0.3), c)
	for g in _dados.gates:
		var c := Jornada.celula(g.to)
		if c.is_empty():  # nos mundos menores, a borda não tem vizinha deste lado
			continue
		var livre: bool = Jornada.nivel_fama() >= int(c.fame)
		var p := _chao(g.pos[0], g.pos[1])
		_ponto("Ir para " + c.name if livre else "%s  (pede fama: %s)" % [c.name, Jornada.regras().ranks[int(c.fame)][1]], p, _viajar.bind(g.to), Estilo.DESTAQUE if livre else Color(1, 0.55, 0.45), null)
	partida.marcas = pontos.filter(func(x): return x.nome != "").map(func(x): return {"pos": Vector2(x.pos.x, x.pos.z), "nome": x.nome, "cor": x.cor})


func _pessoa(nome: String, modelo: String, pos: Array, giro: float, arma: String, cores: Dictionary, chefe := false) -> Combatente:
	var cat: Catalogo = Dados.catalogo
	var est := EstadoCombate.new(cat.ator(Jornada.inimigo("guardiao") if chefe else "actor.duelista"), cat)
	est.nome = nome
	for k in 2:
		est.armas[k] = {}
	if arma != "":
		est.armas[0] = cat.arma(arma)
	elif chefe:
		est.armas[0] = cat.arma(cat.ator(Jornada.inimigo("guardiao")).weapons[0])
	var c := Combatente.new()
	c.cores = cores
	c.configurar(est, modelo)
	partida.combatentes.add_child(c)
	c.collision_layer = 1
	c.global_position = _chao(pos[0], pos[1])
	c.olhar_para(Vector3(-sin(deg_to_rad(giro)), 0, -cos(deg_to_rad(giro))))
	return c


func _ponto(nome: String, pos: Vector3, acao: Callable, cor: Color, quem: Combatente) -> void:
	var l := Label3D.new()
	l.text = nome
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 100 if quem else 150
	l.pixel_size = 0.005
	l.outline_size = 26
	l.modulate = cor
	l.outline_modulate = Color(0.03, 0.05, 0.06, 0.9)
	l.visibility_range_end = 45.0 if quem else 130.0
	partida.combatentes.add_child(l)
	l.global_position = pos + Vector3.UP * (3.4 if quem == null else quem.altura() + 0.5)
	pontos.append({"nome": nome, "pos": pos, "acao": acao, "cor": cor, "quem": quem})


func _conversar() -> void:
	var l: Array = Jornada.regras().gossip
	partida.aviso.emit("“%s”" % l[randi() % l.size()])


# --- Saqueadores ---

func _bando(q: Dictionary) -> void:
	_por_bando(Vector2(q.pos[0], q.pos[1]), {"name": "Esconderijo", "center_xz": q.pos, "radius_m": 14.0}, 3.0)
	partida.combatentes.add_child(_placa("Saqueadores", _chao(q.pos[0], q.pos[1]) + Vector3.UP * 4.0))


func _placa(txt: String, p: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = txt
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 130
	l.pixel_size = 0.005
	l.outline_size = 18
	l.modulate = Color(1, 0.45, 0.38)
	l.visibility_range_end = 70.0
	l.position = p
	return l


func _emboscada() -> void:
	var p := Vector2(_eu().global_position.x, _eu().global_position.z)
	_por_bando(p.move_toward(Vector2.ZERO, 15.0), {}, 2.5)
	partida.aviso.emit("Emboscada! Saqueadores cercam a estrada.")


func _por_bando(meio: Vector2, lugar: Dictionary, abre: float) -> void:
	var membros := []
	var i := 0
	for x in Jornada.bando():
		for k in int(x[1]):
			i += 1
			var p: Vector2 = partida._distribuidor.livre_perto(meio + Vector2.from_angle(i * 2.4) * abre, membros.map(func(m): return Vector2(m.global_position.x, m.global_position.z)), 1.6)
			membros.append(partida.entrar_inimigo(Dados.catalogo.ator(Jornada.inimigo(x[0])), p, lugar))
	grupos.append(membros)


func _ao_cairem(lista: Array) -> void:
	if _saindo or _eu() == null:
		return
	if lista.has(_eu()):
		_cair()
		return
	for g in grupos.duplicate():
		if g.all(func(c): return not is_instance_valid(c) or not c.estado.vivo()):
			grupos.erase(g)
			Jornada.abrir_luta("bandits")
			_guardar_corpo()
			for t in Jornada.concluir(true, _eu().estado.vida_pct(), _itens()):
				partida.aviso.emit(t)
			Sons.interface("vitoria", -8.0)
			_escrever_titulo()


func _cair() -> void:
	_saindo = true
	Jornada.abrir_luta("bandits")
	var t := Jornada.concluir(false, 0, _itens())
	partida.aviso.emit("Você caiu e acordou no meio da região.")
	for x in t:
		partida.aviso.emit(x)
	await get_tree().create_timer(3.2).timeout
	_recarregar()


# --- Corpo e jornada ---

func _itens() -> Dictionary:
	var r := {}
	for x in partida.config.utils:
		r[x[0]] = 0
	for u in _eu().estado.utils:
		if not u.is_empty():
			r[u.ref] = int(u.qtd)
	return r


func _guardar_corpo() -> void:
	var c := _eu()
	if c == null or not c.estado.vivo():
		return
	Jornada.d.vida = c.estado.vida_pct()
	Jornada.d.itens.merge(_itens(), true)
	Jornada.d.onde = [snappedf(c.global_position.x, 0.1), snappedf(c.global_position.z, 0.1)]


## O que foi comprado, bebido ou trocado nas janelas passa para o corpo.
func vestir() -> void:
	if _eu() == null:
		return
	var e := _eu().estado
	var d := Jornada.d
	var cat: Catalogo = Dados.catalogo
	var traje := Ferraria.traje(Jornada.tema())
	if traje != e.itens_traje:
		e.vestir(traje)
		if _eu().visual:
			_eu().visual.trocar_traje(traje)
	for it in Ferraria.armas():
		Ferraria.registrar(it)
	e.vida = clampi(roundi(d.vida * e.vida_max / 100.0), 1, e.vida_max)
	partida.config.utils = Jornada.utils()
	var armas := Jornada.armas_daqui()
	for k in 2:
		e.utils[k] = {"uid": 0, "ref": partida.config.utils[k][0], "qtd": partida.config.utils[k][1], "reg": cat.item(partida.config.utils[k][0])} if k < partida.config.utils.size() else {}
		e.armas[k] = cat.arma(armas[k]) if k < armas.size() else {}
	if e.arma_atual().id == "weapon.punhos" or e.armas[e.espaco].is_empty():
		e.espaco = 0
	var ms: Array = Jornada.magias_equipadas().map(func(id): return cat.item(id))
	if ms != e.magias:
		e.equipar_magias(ms)


# --- Janelas e teclas ---

func _abrir(tela: Callable) -> void:
	if _saindo or _eu() == null or not _eu().estado.vivo():
		return
	_guardar_corpo()
	_mundo.visible = true
	_dica.visible = false
	hud.set_process_unhandled_input(false)
	PlayerInput.mouse_livre = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	tela.call()


func _fechar() -> void:
	_mundo.visible = false
	get_tree().paused = false
	PlayerInput.mouse_livre = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.set_process_unhandled_input.call_deferred(true)
	vestir()
	_escrever_titulo()
	if _mundo.recado != "":
		partida.aviso.emit(_mundo.recado)
		_mundo.recado = ""


func mais_perto() -> Dictionary:
	var melhor := {}
	var md := ALCANCE
	for p in pontos:
		var d: float = Regras.distancia_h(p.pos, _eu().global_position)
		var alcance: float = ALCANCE + (p.quem.estado.raio if p.quem else 2.0)
		if d < alcance and d - alcance < md - ALCANCE:
			md = d - alcance + ALCANCE
			melhor = p
	return melhor


func _process(_d: float) -> void:
	if _mundo.visible or _eu() == null or not _eu().estado.vivo() or get_tree().paused:
		_dica.visible = false
		return
	var p := mais_perto()
	_dica.visible = not p.is_empty()
	if _dica.visible:
		_dica_txt.text = "E   " + (p.nome if p.nome != "" else "Conversar")
	for q in pontos:
		if q.quem and Regras.distancia_h(q.pos, _eu().global_position) < 7.0:
			q.quem.olhar_para(q.quem.frente.slerp(Regras.horizontal(_eu().global_position - q.pos).normalized(), 0.08))


func _unhandled_input(ev: InputEvent) -> void:
	if _mundo.visible:
		if (ev.is_action_pressed("soltar_mouse") or ev.is_action_pressed("placar")) and _mundo.pode_fechar:
			get_viewport().set_input_as_handled()
			_fechar()
		return
	if get_tree().paused or _saindo or _eu() == null:
		return
	if ev.is_action_pressed("apanhar"):
		var p := mais_perto()
		if not p.is_empty():
			p.acao.call()
	elif ev is InputEventKey and ev.pressed and not ev.echo and (ev.physical_keycode == KEY_I or ev.is_action("placar")):
		_abrir(_mundo.mochila)


func _viajar(para: Array) -> void:
	_guardar_corpo()
	var de: Array = Jornada.d.pos.duplicate()
	var e := Jornada.viajar(para)
	if e != "":
		partida.aviso.emit(e)
		return
	Jornada.d.entrada = de
	Jornada.salvar()
	_recarregar()


func _recarregar() -> void:
	_saindo = true
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/Mundo.tscn")


## Sair pela pausa: volta ao mapa do mundo, com a vida e os itens como estão.
func _ao_sair() -> void:
	_saindo = true
	_guardar_corpo()
	Jornada.d.na_regiao = false
	Jornada.salvar()
