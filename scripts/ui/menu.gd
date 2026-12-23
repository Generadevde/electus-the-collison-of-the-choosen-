extends Node3D
## Menu inicial. Fundo: o Pátio com o personagem. Opções de linha de comando vão direto para a partida.

var _ui: Control
var _painel: Control
var _cfg := {"modo": "mode.battle_royale", "dificuldade": "difficulty.normal", "armas": true, "assistir": false, "arenas": {}, "modelo": "cavaleiro", "tema": "", "clima": {}, "regime": "equilibrado", "elenco": true}
var _regras := {}            ## cópia editável do modo escolhido (mesmo formato de match_modes)
var _heroi: Node3D
var _erro: Label
var _fichas := {}            ## id -> registro dos personagens criados


func _ready() -> void:
	var op := Opcoes.ler()
	for k in ["br", "modo", "auto", "so-bots", "duelo", "catalogo"]:
		if op.has(k):
			get_tree().change_scene_to_file.call_deferred("res://scenes/Main.tscn")
			return
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not Dados.catalogo.valido():
		get_tree().change_scene_to_file.call_deferred("res://scenes/Main.tscn")
		return
	_montar_fundo()
	_montar_interface()
	if Sessao.no_salao:
		_cfg.tema = Jornada.tema()
		_cfg.modelo = Jornada.d.modelo
		nova_partida()
	elif not Sessao.forja.is_empty():
		forja.call_deferred()  # de volta do teste de uma peça
	if op.has("tela"):
		call(String(op.tela))
	Fotografo.se_pedido(self, op)


func _montar_fundo() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var a := Arena.new()
	add_child(a)
	a.montar(Dados.catalogo.mapa("map.patio"))
	var cam := Camera3D.new()
	cam.fov = 50
	cam.position = Vector3(-5.2, 1.9, 4.4)
	add_child(cam)
	cam.look_at(Vector3(-4.1, 1.35, 0.0))
	_por_heroi(_cfg.modelo)


func _por_heroi(modelo: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _heroi:
		_heroi.queue_free()
	var ficha: Dictionary = _fichas.get(modelo, {})
	var arma: Dictionary = {} if ficha.get("weapons", [0]).is_empty() else Dados.catalogo.arma("weapon.rifle" if modelo in ["androide", "sentinela"] else "weapon.espada")
	_heroi = Aparencia.boneco(ficha.get("model", modelo), ficha.get("colors", {}), arma)
	_heroi.position = Vector3(-4.75, 0, 0.5)
	_heroi.rotation_degrees.y = -18
	add_child(_heroi)


func _montar_interface() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.theme = Estilo.tema()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(_ui)
	var faixa := ColorRect.new()
	faixa.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	faixa.offset_right = 620
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://scripts/ui/faixa.gdshader")
	faixa.material = sm
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(faixa)
	var v := VBoxContainer.new()
	v.position = Vector2(64, 48)
	v.custom_minimum_size.x = 360
	v.add_theme_constant_override("separation", 14)
	_ui.add_child(v)
	var s := Simbolo.new()
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(s)
	var t := Estilo.rotulo("ELECTUS", 58)
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.spacing_glyph = 10
	t.add_theme_font_override("font", f)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var esp := Control.new()
	esp.custom_minimum_size.y = 18
	v.add_child(esp)
	for b in _itens_do_menu():
		var bt := Estilo.botao(b[0], b[1])
		bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bt.custom_minimum_size = Vector2(360, 52)
		bt.add_theme_font_size_override("font_size", 23)
		v.add_child(bt)


func _itens_do_menu() -> Array:
	if Sessao.no_salao:
		return [["◆   Voltar ao mundo", _mundo], ["⚔   Montar partida", nova_partida]]
	return [["▶   Jogar", jogar], ["⚒   Criações", criacoes], ["◎   Treinamento", _treinar], ["★   Perfil", perfil], ["⚙   Configurações", configuracoes], ["⏻   Sair", func(): get_tree().quit()]]


func _abrir_painel(titulo: String, filhos: Array, largura := 640) -> void:
	if _painel:
		_painel.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	var t := Estilo.rotulo(titulo, 36)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(HSeparator.new())
	for f in filhos:
		v.add_child(f)
	var m := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 18)
	m.add_child(v)
	var p := Estilo.painel([m])
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.custom_minimum_size.x = largura
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 70)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	_ui.add_child(p)
	_painel = p


func _escolher_modo(id: String, reg: Dictionary) -> void:
	_cfg.modo = id
	_regras = reg.duplicate(true)
	nova_partida.call_deferred()


func nova_partida() -> void:
	var cat: Catalogo = Dados.catalogo
	if _regras.is_empty():
		_regras = cat.item(_cfg.modo).duplicate(true)
	var r := _regras
	var modos := cat.lista("match_modes").map(func(m): return [m.name, m.id])
	var registros := {}
	for m in cat.lista("match_modes"):
		registros[m.id] = m
	var mapas := cat.lista("maps").filter(func(m): return not m.loot_points.is_empty() or not r.loot or not r.weapons.is_empty()).map(func(m): return [m.name, m.id])
	_cfg.arenas = {}
	_fichas = {}
	for c in Criacoes.listar():
		if not c.erros.is_empty():
			continue
		if c.tipo == "arena":
			mapas.append(["★ " + c.nome, c.alvo])
			_cfg.arenas[c.alvo] = c.id
		elif c.tipo == "personagem":
			_fichas[c.alvo] = Criacoes.abrir(c.id).item(c.alvo)
		elif c.tipo == "regras":
			modos.append(["★ " + c.nome, c.alvo])
			registros[c.alvo] = Criacoes.abrir(c.id).item(c.alvo)
	if not mapas.any(func(m): return m[1] == r.map):
		r.map = mapas[0][1]
	var refaz := func(campo: String, x): r[campo] = x; nova_partida.call_deferred()
	var temas := [["Do mapa", ""]] + cat.lista("themes").map(func(t): return [t.name, t.id])
	var pers := Aparencia.escolhas()
	for f in _fichas.values():
		pers.push_front(["★ " + f.name, f.id])
	var inicios := Inicios.MODOS.filter(func(x): return x[1] != "equipes" or r.teams > 0 or r.has("waves"))
	if r.teams == 0 and not r.has("waves") and r.start == "equipes":
		r.start = "aleatorio"
	var ondas: bool = r.has("waves")
	var numeros := [1, 3, 5, 7, 9, 11, 15].filter(func(n): return n + 1 >= r.teams) if not ondas else [0, 1, 2, 3]
	# Arenas grandes aceitam mais gente: 24 no Vale e criações de 300 m; até 100 nas de 500 m ou mais (Vastidão),
	# onde foi medido (Marco 7). Nas pequenas, no máximo 16.
	var lado: float = _tamanho_do_mapa(r.map)
	if lado >= 500.0 and not ondas:
		numeros.append_array([23, 31, 49, 74, 99])
	elif lado >= 300.0 and not ondas:
		numeros.append(23)
	elif r.participants > 16:
		r.participants = 16
	if r.participants > (100 if lado >= 500.0 else 24 if lado >= 300.0 else 16):
		r.participants = 24 if lado >= 300.0 else 16
	if not numeros.has(int(r.participants) - 1):
		numeros.append(int(r.participants) - 1)
	numeros.sort()
	var esq := [
		Estilo.escolha("Modo", modos, _cfg.modo, func(x): _escolher_modo(x, registros[x])),
		Estilo.escolha("Mapa", mapas, r.map, func(x): refaz.call("map", x)),
		miniatura_mapa(r.map, 150),
		Estilo.escolha("Tema", temas, _cfg.tema, func(x): _cfg.tema = x),
		Estilo.escolha("Aliados" if ondas else "Bots", numeros.map(func(n): return [str(n), n]), int(r.participants) - 1, func(x): r.participants = x + 1),
		Estilo.escolha("Dificuldade", cat.lista("difficulties").map(func(d): return [d.name, d.id]), _cfg.dificuldade, func(x): _cfg.dificuldade = x),
		Estilo.escolha("Personagem", pers, _cfg.modelo, func(x): _cfg.modelo = x; _por_heroi(x)),
		Estilo.escolha("Início", inicios, r.start, func(x): r.start = x),
		_linha_magias(r),
		Estilo.escolha("Fichas", [["Equilibradas", "equilibrado"], ["Livres", "livre"]], _cfg.regime, func(x): _cfg.regime = x),
		Estilo.marcar("Só assistir", _cfg.assistir, func(x): _cfg.assistir = x)]
	var dir := [
		Estilo.escolha("Equipes", [["Cada um por si", 0], ["2", 2], ["3", 3], ["4", 4]], int(r.teams), func(x): refaz.call("teams", x)),
		Estilo.escolha("Vitória", [["Último de pé", "last"], ["Eliminações", "score"]], r.victory, _mudar_vitoria),
		Estilo.escolha("Quem cai", [["Fica fora", 0.0], ["Volta em 4 s", 4.0], ["Volta em 8 s", 8.0]], float(r.respawn_s), _mudar_retorno),
		Estilo.escolha("Duração", [["Sem limite", 0.0], ["3 min", 180.0], ["5 min", 300.0], ["10 min", 600.0]], float(r.time_s), func(x): r.time_s = x),
		Estilo.escolha("Rodadas para vencer", [["Partida única", 0], ["2", 2], ["3", 3]], int(r.rounds_to_win), func(x): r.rounds_to_win = x)]
	var climas := [["Do mapa", ""]] + cat.lista("weathers").map(func(w): return [w.name, w.id])
	var linha_clima := HBoxContainer.new()
	var esc_clima := Estilo.escolha("Clima", climas, _cfg.clima.get("base", ""), func(x): _cfg.clima = {"base": x} if x != "" else {})
	esc_clima.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha_clima.add_child(esc_clima)
	linha_clima.add_child(Estilo.botao("Ajustar", _ajustar_clima))
	if ondas:
		# Nas ondas o grupo é um só e a vitória é vencer todas.
		dir = [dir[3]]
	dir.push_front(linha_clima)
	if not _fichas.is_empty():
		dir.append(Estilo.marcar("Meus personagens entre os bots", _cfg.elenco, func(x): _cfg.elenco = x))
	if r.victory == "score":
		dir.insert(2, Estilo.escolha("Limite", [["Só o tempo", 0], ["10", 10], ["15", 15], ["25", 25], ["40", 40]], int(r.score_to_win), func(x): r.score_to_win = x))
	dir.append(Estilo.marcar("Itens pelo mapa", r.loot, func(x): refaz.call("loot", x)))
	if r.loot:
		var tipos := HBoxContainer.new()
		for t in [["Corpo a corpo", "corpo"], ["À distância", "distancia"], ["Cura", "cura"], ["Proteção", "protecao"]]:
			var b := CheckBox.new()
			b.text = t[0]
			b.add_theme_font_size_override("font_size", 15)
			b.button_pressed = r.items.is_empty() or r.items.has(t[1])
			b.toggled.connect(_permitir.bind(t[1]))
			tipos.add_child(b)
		dir.append(tipos)
		dir.append(Estilo.marcar("Minhas armas entre os itens", _cfg.armas, func(x): _cfg.armas = x))
	dir.append(Estilo.marcar("Zona que fecha", r.zone != "", func(x): r.zone = "zone.padrao" if x else ""))
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 26)
	for lista in [esq, dir]:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 10)
		for x in lista:
			v.add_child(x)
		colunas.add_child(v)
	var desc := Estilo.rotulo(r.text, 17, Color(0.65, 0.72, 0.74))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_erro = Estilo.rotulo("", 17, Color(1, 0.6, 0.5))
	var baixo := HBoxContainer.new()
	var nome := LineEdit.new()
	nome.placeholder_text = "Nome destas regras"
	nome.max_length = 30
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	baixo.add_child(nome)
	baixo.add_child(Estilo.botao("Salvar regras", func(): salvar_regras(nome.text)))
	var ini := Estilo.principal("▶   Iniciar partida", _iniciar, 280)
	baixo.add_child(ini)
	_abrir_painel("Nova partida", [desc, colunas, _erro, baixo], 1080)


## Névoa, chuva, luz e o resto, um por um. Parte do clima escolhido, ou do que o mapa tem.
func _ajustar_clima() -> void:
	var cat := Dados.catalogo
	if _cfg.clima.is_empty():
		_cfg.clima = cat.item(_regras.map).get("weather", {"base": "weather.limpo"}).duplicate()
	if cat.item(_cfg.clima.base).has("cycle"):
		_cfg.clima = {"base": "weather.limpo"}  # o dinâmico não tem valores fixos para ajustar
	_abrir_painel("Clima", [Estilo.escolha("Partir de", cat.lista("weathers").filter(func(w): return not w.has("cycle")).map(func(w): return [w.name, w.id]), _cfg.clima.base,
		func(x): _cfg.clima = {"base": x}; _ajustar_clima.call_deferred())]
		+ Clima.controles(cat, _cfg.clima, func(): pass)
		+ [Estilo.rotulo("Névoa, chuva e noite encurtam a visão dos bots também.", 16, Color(0.65, 0.72, 0.74)), Estilo.principal("Pronto", nova_partida, 220)], 640)


func _linha_magias(r: Dictionary) -> Control:
	var l := HBoxContainer.new()
	var m := Estilo.marcar("Magias (Q, F, G)", r.spells, func(x): r.spells = x)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(m)
	l.add_child(Estilo.botao("Escolher", _escolher_magias))
	return l


## Magias prontas e criadas que o jogador pode levar, pelo catálogo com as criações.
static func _magias_possiveis() -> Catalogo:
	return Criacoes.catalogo_com("", false, false)


func _escolher_magias() -> void:
	var cat := _magias_possiveis()
	var todas := cat.do_jogador("spells")
	var minhas: Array = Preferencias.obter("magias").filter(func(x): return not cat.item(x).is_empty())
	while minhas.size() < 3:
		minhas.append(todas.filter(func(x): return not minhas.has(x.id))[0].id)
	var linhas := []
	for i in 3:
		var m: Dictionary = cat.item(minhas[i])
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 14)
		var ic := IconeMagia.new()
		ic.tecla = ["Q", "F", "G"][i]
		ic.fixar(m)
		l.add_child(ic)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Estilo.escolha("", todas.map(func(x): return [x.name, x.id]), m.id, func(x): _trocar_magia(minhas, i, x)))
		var t := Estilo.rotulo((Magia.explicar(m, cat.dados.magic) if m.has("recipe") else m.text) + ("\nLigar custa %.0f · Ligada, gasta %.1f de energia por segundo" % [m.cost, m.passive.drain_ps] if m.operation == "passive" else "\nEnergia %.0f · Recarga %.0f s" % [m.cost, m.cooldown_s]), 15, Color(0.65, 0.72, 0.74))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(t)
		l.add_child(v)
		linhas.append(l)
	var b := HBoxContainer.new()
	b.add_child(Estilo.botao("Criar magia", _criar_magia))
	var ok := Estilo.principal("Pronto", nova_partida, 220)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_child(ok)
	_abrir_painel("Suas magias", linhas + [b], 720)


func _trocar_magia(minhas: Array, i: int, id: String) -> void:
	var j := minhas.find(id)
	if j >= 0:
		minhas[j] = minhas[i]  # já estava em outra tecla: trocam de lugar
	minhas[i] = id
	_regras.spells = true
	Preferencias.definir("magias", minhas)
	_escolher_magias.call_deferred()


func _mudar_vitoria(x: String) -> void:
	_regras.victory = x
	if x == "score" and _regras.score_to_win == 0:
		_regras.score_to_win = 15
	_coerente()


func _mudar_retorno(x: float) -> void:
	_regras.respawn_s = x
	_coerente()


## Último de pé com retorno não acaba nunca sem tempo: liga 5 minutos.
func _coerente() -> void:
	if _regras.victory == "last" and _regras.respawn_s > 0 and _regras.time_s == 0:
		_regras.time_s = 300.0
	nova_partida.call_deferred()


func _permitir(sim: bool, t: String) -> void:
	var l: Array = _regras["items"] if not _regras["items"].is_empty() else ["corpo", "distancia", "cura", "protecao"]
	l = l.filter(func(x): return x != t)
	if sim:
		l.append(t)
	if l.is_empty():
		_erro.text = "Deixe pelo menos um tipo de item, ou desligue os itens."
		nova_partida.call_deferred()
		return
	_regras["items"] = l if l.size() < 4 else []


func salvar_regras(nome: String) -> bool:
	nome = nome.strip_edges()
	if nome == "":
		_erro.text = "Dê um nome às regras antes de salvar."
		return false
	var reg := _regras.duplicate(true)
	reg.id = "mode." + Criacoes.novo_id("regras")
	reg.name = nome
	reg.text = "Regras salvas por você."
	# A arena criada não existe dentro do arquivo das regras: fica o mapa do modo base.
	if _cfg.arenas.has(reg.map):
		reg.map = "map.vale"
	var e := Criacoes.salvar(Criacoes.nova("regras", nome, reg))
	if not e.is_empty():
		_erro.text = e[0]
		return false
	_escolher_modo(reg.id, reg)
	return true


func _iniciar() -> void:
	var c := Criacoes.catalogo_com(_cfg.arenas.get(_regras.map, ""), _cfg.armas)
	var teste := c.dados.duplicate(true)
	if not teste.is_empty():
		var reg := _regras.duplicate(true)
		reg.id = "mode.em_uso"
		teste.match_modes.append(reg)
		c = Catalogo.de_dicionario(teste)
	if not c.valido():
		_erro.text = c.erros[0].trim_prefix("mode.em_uso: ")
		return
	Dados.catalogo = c
	Sessao.config = Sessao.de_modo(_regras)
	Sessao.config.merge({"dificuldade": _cfg.dificuldade, "modelo": _cfg.modelo, "so_bots": _cfg.assistir, "tema": _cfg.tema, "clima": _cfg.clima, "regime": _cfg.regime}, true)
	Sessao.config.magias_do_jogador = Preferencias.obter("magias").filter(func(x): return not Dados.catalogo.item(x).is_empty())
	if _fichas.has(_cfg.modelo):
		Sessao.config.personagem = _cfg.modelo
		Sessao.config.modelo = _fichas[_cfg.modelo].model
	if _cfg.elenco:
		Sessao.config.elenco = _fichas.keys().filter(func(x): return x != _cfg.modelo)
	if Sessao.no_salao:
		Sessao.volta = "res://scenes/Mundo.tscn"
		Sessao.config.salao = true
	# Arenas grandes levam alguns segundos para montar: mostra o aviso antes de travar a tela.
	_abrir_painel("Preparando a arena…", [], 620)
	for i in 3:
		await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


## O jogo é o mundo: continua a jornada guardada ou começa outra.
func jogar() -> void:
	if Jornada.d.is_empty() and not Jornada.carregar():
		_mundo()
		return
	var d := Jornada.d
	var cont := Estilo.principal("Continuar", _mundo)
	var nova := Estilo.botao("Começar outra jornada", _confirmar_nova)
	_abrir_painel("O mundo", [Estilo.rotulo("%s  ·  %s  ·  dia %d" % [d.nome, Jornada.posto(), d.dia], 24), Estilo.rotulo("%s  ·  %d moedas" % [Jornada.aqui().name, d.moedas], 19, Color(0.65, 0.72, 0.74)), cont, nova], 560)


func _confirmar_nova() -> void:
	var t := Estilo.rotulo("A jornada de %s será apagada e não dá para desfazer." % Jornada.d.nome, 20)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_abrir_painel("Começar outra?", [t, Estilo.principal("Ficar com a atual", jogar), Estilo.botao("Apagar e começar outra", func():
		Jornada.apagar()
		_mundo())], 560)


func _mundo() -> void:
	Sessao.no_salao = false
	get_tree().change_scene_to_file("res://scenes/Mundo.tscn")


func _duelo() -> void:
	Sessao.config = Sessao.de_modo(Dados.catalogo.item("mode.duelo"))
	Sessao.config.dificuldade = ""
	Sessao.config.modelo = _fichas[_cfg.modelo].model if _fichas.has(_cfg.modelo) else _cfg.modelo
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _criar_arena() -> void:
	Sessao.edicao = EdicaoArena.nova("Minha arena")
	get_tree().change_scene_to_file("res://scenes/EditorArena.tscn")


func _criar_arma() -> void:
	Sessao.arma = EdicaoArma.nova("Minha arma")
	get_tree().change_scene_to_file("res://scenes/EditorArma.tscn")


## Armas, armaduras e relíquias por componentes, com tudo liberado.
func forja() -> void:
	var b := Bancada.new()
	b.livre = true
	if not Sessao.forja.is_empty():
		b.it = Sessao.forja
		b.tema = "theme." + Sessao.forja.theme
		Sessao.forja = {}
	b.fechou.connect(criacoes)
	b.testar.connect(func(it):
		Sessao.forja = it
		Dados.catalogo.dados = Dados.catalogo.dados.duplicate(true)
		Sessao.config = Sessao.treino()
		Sessao.config.tema = "theme." + it.theme
		if Forja.e_arma(it):
			Dados.catalogo.por_peca(it)
			Sessao.config.armas = ["weapon.forja_" + it.uid, Sessao.config.armas[0]]
		else:
			Sessao.config.traje = [it]
		get_tree().change_scene_to_file("res://scenes/Main.tscn"))
	_abrir_painel("", [b], 1260)
	var v := b.get_parent()
	v.get_child(0).hide()
	v.get_child(1).hide()
	_painel.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.05, 0.07, 0.085, 0.98), Color(0.23, 0.31, 0.33), 1, 12))
	# Num CenterContainer o painel encolhe de volta depois que os textos se ajeitam.
	var meio := CenterContainer.new()
	meio.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(meio)
	_painel.reparent(meio)
	_painel = meio


func _criar_magia() -> void:
	Sessao.oficina = false
	Sessao.magia = EdicaoMagia.por_receita()
	get_tree().change_scene_to_file("res://scenes/EditorMagia.tscn")


func _criar_efeito() -> void:
	Sessao.efeito = EdicaoEfeito.novo("Meu efeito")
	get_tree().change_scene_to_file("res://scenes/EditorEfeito.tscn")


var _ouvir: AudioStreamPlayer


## Editor simples de áudio: importar, ouvir, volume, repetição, origem e em que momento toca.
func meus_sons() -> void:
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 12)
	for r in AudioProprio.lista():
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 8)
		var n := Estilo.rotulo(r.nome, 19)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.clip_text = true
		l.add_child(n)
		l.add_child(Estilo.botao("Ouvir", _ouvir_som.bind(r.id)))
		l.add_child(Estilo.marcar("Repetir", r.repetir, func(x): AudioProprio.mudar(r.id, "repetir", x)))
		var ap := Estilo.botao("Apagar", func(): pass)
		ap.pressed.connect(func():
			if ap.text == "Apagar":
				ap.text = "Confirmar?"
			else:
				_parar_som()
				AudioProprio.apagar(r.id)
				meus_sons.call_deferred())
		l.add_child(ap)
		lista.add_child(l)
		var l2 := HBoxContainer.new()
		l2.add_theme_constant_override("separation", 14)
		for x in [Estilo.escolha("Toca em", AudioProprio.GATILHOS, r.gatilho, func(x): AudioProprio.mudar(r.id, "gatilho", x); meus_sons.call_deferred()),
				Estilo.deslizador("Volume", 0.0, 1.5, 0.05, r.volume, func(x): AudioProprio.mudar(r.id, "volume", x))]:
			x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l2.add_child(x)
		lista.add_child(l2)
		var origem := LineEdit.new()
		origem.placeholder_text = "Autor, origem ou licença (para lembrar depois)"
		origem.text = r.origem
		origem.text_changed.connect(func(x): AudioProprio.mudar(r.id, "origem", x))
		lista.add_child(origem)
		lista.add_child(HSeparator.new())
	if AudioProprio.lista().is_empty():
		lista.add_child(Estilo.rotulo("Nenhum arquivo importado.", 19, Color(0.65, 0.72, 0.74)))
	var rol := ScrollContainer.new()
	rol.custom_minimum_size.y = 430
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.add_child(lista)
	_erro = Estilo.rotulo("OGG, MP3 ou WAV de até 20 MB. O arquivo é copiado para a pasta do jogo.", 17, Color(0.65, 0.72, 0.74))
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	topo.add_child(Estilo.principal("+  Importar arquivo", func(): _escolher_arquivo(["*.ogg,*.mp3,*.wav;Áudio"], _importar_som), 220))
	topo.add_child(Estilo.botao("Parar", _parar_som))
	topo.add_child(Estilo.botao("Voltar", func(): _parar_som(); configuracoes()))
	_abrir_painel("Meus sons e músicas", [topo, _erro, rol], 820)


func _ouvir_som(id: String) -> void:
	_parar_som()
	var f := AudioProprio.abrir(id)
	if f.is_empty():
		return
	_ouvir = AudioStreamPlayer.new()
	_ouvir.stream = f.fluxo
	_ouvir.volume_db = linear_to_db(maxf(f.volume, 0.001))
	add_child(_ouvir)
	_ouvir.play()


func _parar_som() -> void:
	if is_instance_valid(_ouvir):
		_ouvir.queue_free()


func _importar_som(caminho: String) -> void:
	var e := AudioProprio.importar(caminho)
	meus_sons()
	if e != "":
		_erro.text = e
		_erro.modulate = Color(1, 0.6, 0.5)


func _escolher_arquivo(filtros: Array, feito: Callable, salvar_como := "") -> void:
	var d := FileDialog.new()
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = true
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILE if salvar_como == "" else FileDialog.FILE_MODE_SAVE_FILE
	d.filters = PackedStringArray(filtros)
	d.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if salvar_como != "":
		d.current_file = salvar_como
	d.file_selected.connect(func(c): d.queue_free(); feito.call(c))
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered(Vector2i(900, 600))


func perfil() -> void:
	var d := Perfil.dados()
	var n := Perfil.nivel(d.xp, Dados.catalogo.dados.progression)
	var cinza := Color(0.65, 0.72, 0.74)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 14)
	var nome := LineEdit.new()
	nome.text = d.nome
	nome.max_length = 20
	nome.custom_minimum_size.x = 240
	nome.text_submitted.connect(func(x): Perfil.renomear(x); nome.release_focus())
	nome.focus_exited.connect(func(): Perfil.renomear(nome.text))
	topo.add_child(nome)
	topo.add_child(Estilo.rotulo("Nível %d  ·  %s" % [n.nivel, Perfil.titulo(n.nivel)], 22, Estilo.DESTAQUE))
	var barra := Estilo.barra(Estilo.DESTAQUE, Vector2(180, 14))
	barra.max_value = n.falta
	barra.value = n.tem
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	topo.add_child(barra)
	topo.add_child(Estilo.rotulo("%d / %d XP" % [n.tem, n.falta], 17, cinza))
	var resumo := Estilo.rotulo("Partidas: %d   ·   Vitórias: %d   ·   Eliminações: %d   ·   Dano: %d   ·   %d min" % [d.partidas, d.vitorias, d.eliminacoes, d.dano, d.tempo / 60.0], 19)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 34)
	var temas := {}
	for t in d.temas:
		temas[Dados.catalogo.item(t).get("name", t)] = d.temas[t]
	var pers := {}
	for p in d.personagens:
		pers[d.personagens[p].get("nome", p)] = d.personagens[p]
	for g in [["Por modo", d.modos], ["Por tema", temas], ["Personagens", pers]]:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Estilo.rotulo(g[0], 18, cinza))
		for k in g[1].keys().slice(0, 6):
			v.add_child(Estilo.rotulo("%s: %d de %d" % [k, g[1][k].vitorias, g[1][k].partidas], 17))
		if g[1].is_empty():
			v.add_child(Estilo.rotulo("—", 17))
		cols.add_child(v)
	var feitas := PackedStringArray()
	for c in Perfil.CONQUISTAS:
		feitas.append(("★ " if d.conquistas.has(c) else "☆ ") + Perfil.CONQUISTAS[c])
	var conq := Estilo.rotulo("   ".join(feitas), 16)
	conq.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hist := VBoxContainer.new()
	hist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for h in d.historico.slice(0, 30):
		hist.add_child(Estilo.rotulo("%s   %s, %s   ·   %s   ·   %d elim.   ·   +%d XP" % [h.quando, h.modo, h.mapa,
			"Vitória" if h.venceu else "Empate" if h.empate else "%dº de %d" % [h.posicao, h.participantes], h.eliminacoes, h.xp], 16, Color.WHITE if h.venceu else cinza))
	if d.historico.is_empty():
		hist.add_child(Estilo.rotulo("Nenhuma partida concluída ainda.", 17, cinza))
	var rol := ScrollContainer.new()
	rol.custom_minimum_size.y = 190
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.add_child(hist)
	var pe := HBoxContainer.new()
	pe.add_theme_constant_override("separation", 10)
	pe.add_child(Estilo.botao("Novo perfil", func(): Perfil.trocar("", "Jogador"); perfil.call_deferred(), 150))
	var outros := Perfil.outros()
	if not outros.is_empty():
		pe.add_child(Estilo.escolha("Trocar para", [["Escolha", ""]] + outros, "", func(x):
			if x != "":
				Perfil.trocar(x)
				perfil.call_deferred()))
	pe.add_child(Estilo.rotulo("O perfil atual fica guardado.", 16, cinza))
	_abrir_painel("Perfil", [topo, resumo, cols, conq, Estilo.rotulo("Últimas partidas", 18, cinza), rol, pe], 860)


func _criar_personagem() -> void:
	Sessao.personagem = EdicaoPersonagem.nova("Meu personagem")
	get_tree().change_scene_to_file("res://scenes/EditorPersonagem.tscn")


func _treinar() -> void:
	Sessao.config = Sessao.treino()
	Sessao.config.modelo = _fichas[_cfg.modelo].model if _fichas.has(_cfg.modelo) else _cfg.modelo
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func criacoes() -> void:
	var novas := HBoxContainer.new()
	novas.alignment = BoxContainer.ALIGNMENT_CENTER
	novas.add_theme_constant_override("separation", 8)
	for n in [["+ Arena", _criar_arena], ["+ Arma", _criar_arma], ["+ Personagem", _criar_personagem], ["+ Magia", _criar_magia], ["⚒ Forja", forja], ["+ Efeito visual", _criar_efeito]]:
		novas.add_child(Estilo.principal(n[0], n[1], 130))
	_erro = Estilo.rotulo("", 17, Color(1, 0.6, 0.5))
	var baixo := HBoxContainer.new()
	baixo.add_child(Estilo.botao("Importar criação de um arquivo", func(): _escolher_arquivo(["*.json;Criação do Electus"], func(c): _avisar_criacao(Criacoes.importar(c), "Criação importada."))))
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var todas := Criacoes.listar()
	if todas.is_empty():
		lista.add_child(Estilo.rotulo("Nenhuma criação salva ainda.", 19, Color(0.65, 0.72, 0.74)))
	for c in todas:
		lista.add_child(_linha_criacao(c))
	var rol := ScrollContainer.new()
	rol.custom_minimum_size.y = 420
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.add_child(lista)
	_abrir_painel("Criações", [novas, rol, baixo, _erro], 900)


func _avisar_criacao(erro: String, certo: String) -> void:
	criacoes()
	_erro.text = erro if erro != "" else certo
	if erro == "":
		_erro.modulate = Color(0.6, 1.6, 1.4)


func _linha_criacao(c: Dictionary) -> Control:
	var l := HBoxContainer.new()
	var ok: bool = c.erros.is_empty()
	var t := Estilo.rotulo("%s  %s" % [{"arena": "▦", "arma": "⚔", "regras": "☰", "personagem": "♟", "magia": "✦", "efeito": "✺"}.get(c.tipo, "⚠"), c.nome], 20, Color.WHITE if ok else Color(1, 0.6, 0.5))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	t.tooltip_text = "" if ok else "\n".join(c.erros.slice(0, 3))
	if ok and c.tipo == "arena":
		l.add_child(miniatura_mapa(c.alvo, 52, c.id))
	l.add_child(t)
	if ok:
		l.add_child(Estilo.botao("Abrir", _abrir_criacao.bind(c)))
		l.add_child(Estilo.botao("Duplicar", func(): Criacoes.duplicar(c.id); criacoes()))
		l.add_child(Estilo.botao("Exportar", func(): _escolher_arquivo(["*.json;Criação do Electus"], func(d): _avisar_criacao(Criacoes.exportar(c.id, d), "Criação exportada."), Criacoes.nome_para_exportar(c.id))))
	elif Criacoes.tem_backup(c.id):
		l.add_child(Estilo.botao("Restaurar cópia", func(): Criacoes.restaurar(c.id); criacoes()))
	var ap := Estilo.botao("Apagar", func(): pass)
	ap.pressed.connect(func():
		if ap.text == "Apagar":
			ap.text = "Confirmar?"
		else:
			Criacoes.apagar(c.id)
			criacoes())
	l.add_child(ap)
	return l


func _abrir_criacao(c: Dictionary) -> void:
	var d := Criacoes.abrir(c.id).dados
	if c.tipo == "regras":
		_escolher_modo(c.alvo, Criacoes.abrir(c.id).item(c.alvo))
	elif c.tipo == "personagem":
		Sessao.personagem = EdicaoPersonagem.de_doc(Criacoes.atualizar(d))
		get_tree().change_scene_to_file("res://scenes/EditorPersonagem.tscn")
	elif c.tipo == "magia":
		Sessao.magia = EdicaoMagia.de_doc(Criacoes.atualizar(d))
		get_tree().change_scene_to_file("res://scenes/EditorMagia.tscn")
	elif c.tipo == "efeito":
		Sessao.efeito = EdicaoEfeito.de_doc(d)
		get_tree().change_scene_to_file("res://scenes/EditorEfeito.tscn")
	elif c.tipo == "arena":
		Sessao.edicao = EdicaoArena.de_doc(d)
		get_tree().change_scene_to_file("res://scenes/EditorArena.tscn")
	else:
		Sessao.arma = EdicaoArma.de_doc(Criacoes.atualizar(d))
		get_tree().change_scene_to_file("res://scenes/EditorArma.tscn")


func configuracoes() -> void:
	_abrir_painel("Configurações", [
		Estilo.deslizador("Volume geral", 0.0, 1.0, 0.05, Preferencias.obter("volume"), func(x): Preferencias.definir("volume", x)),
		Estilo.deslizador("Música", 0.0, 1.0, 0.05, Preferencias.obter("vol_musica"), func(x): Preferencias.definir("vol_musica", x)),
		Estilo.deslizador("Ambiente", 0.0, 1.0, 0.05, Preferencias.obter("vol_ambiente"), func(x): Preferencias.definir("vol_ambiente", x)),
		Estilo.deslizador("Combate", 0.0, 1.0, 0.05, Preferencias.obter("vol_combate"), func(x): Preferencias.definir("vol_combate", x)),
		Estilo.deslizador("Interface", 0.0, 1.0, 0.05, Preferencias.obter("vol_interface"), func(x): Preferencias.definir("vol_interface", x)),
		Estilo.botao("♫   Meus sons e músicas", meus_sons),
		Estilo.botao("⌨   Teclas", teclas),
		Estilo.deslizador("Mouse", 0.2, 3.0, 0.05, Preferencias.obter("sensibilidade"), func(x): Preferencias.definir("sensibilidade", x)),
		Estilo.marcar("Minimapa", Preferencias.obter("minimapa"), func(x): Preferencias.definir("minimapa", x)),
		Estilo.marcar("Efeitos de cinema", Preferencias.obter("cinema"), func(x): Preferencias.definir("cinema", x)),
		Estilo.marcar("Tela cheia", Preferencias.obter("tela_cheia"), func(x): Preferencias.definir("tela_cheia", x)),
		Estilo.marcar("Sincronia vertical", Preferencias.obter("vsync"), func(x): Preferencias.definir("vsync", x))])


var _esperando_tecla := ""      ## ação que vai receber a próxima tecla apertada


## Troca de teclas: clica na ação e aperta a tecla nova. Se outra ação usava essa tecla, as duas trocam.
func teclas() -> void:
	_esperando_tecla = ""
	var trocas: Dictionary = Preferencias.obter("teclas")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 4)
	for t in Entrada.TROCAVEIS:
		var n := Estilo.rotulo(t[1], 18)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(n)
		var ks: Array = Entrada.teclas_de(t[0], trocas)
		var b := Estilo.botao(Entrada.nome_tecla(ks[0]) if ks and ks[0] != KEY_NONE else "—", func(): _esperar_tecla(t[0]), 150)
		b.name = t[0]
		g.add_child(b)
	var rolar := ScrollContainer.new()
	rolar.custom_minimum_size = Vector2(0, 560)
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolar.add_child(g)
	var dica := Estilo.rotulo("Clique numa ação e aperte a tecla nova. Esc cancela.", 16, Color(0.65, 0.72, 0.74))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	linha.add_child(Estilo.botao("Teclas padrão", func(): Preferencias.definir("teclas", {}); teclas()))
	linha.add_child(Estilo.botao("Voltar", configuracoes))
	_abrir_painel("Teclas", [dica, rolar, linha])


func _esperar_tecla(acao: String) -> void:
	_esperando_tecla = acao
	var b := _painel.find_child(acao, true, false) as Button
	if b:
		b.text = "aperte…"


func _input(ev: InputEvent) -> void:
	if _esperando_tecla == "" or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	get_viewport().set_input_as_handled()
	var acao := _esperando_tecla
	_esperando_tecla = ""
	var k: int = (ev as InputEventKey).physical_keycode
	if k != KEY_ESCAPE and k != KEY_ENTER and k != KEY_KP_ENTER:
		Preferencias.definir("teclas", Entrada.trocar(Preferencias.obter("teclas"), acao, k))
	teclas()


static var _miniaturas := {}     ## id do mapa (+ criação) -> textura, para não redesenhar a cada abertura


## Miniatura vista de cima de um mapa do catálogo ou de uma arena criada (o mesmo desenho do minimapa).
func miniatura_mapa(id: String, lado: int, criacao := "") -> Control:
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(lado, lado)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if criacao == "" and _cfg.get("arenas", {}).has(id):
		criacao = _cfg.arenas[id]
	var chave := id + "|" + criacao + "|" + (str(FileAccess.get_modified_time(Criacoes.caminho(criacao))) if criacao != "" else "")
	if not _miniaturas.has(chave):
		var m: Dictionary = Criacoes.abrir(criacao).item(id) if criacao != "" else Dados.catalogo.item(id)
		_miniaturas[chave] = Minimapa.pintar(m) if not m.is_empty() else null
	tr.texture = _miniaturas[chave]
	return tr


func _tamanho_do_mapa(id: String) -> float:
	if _cfg.get("arenas", {}).has(id):
		return float(Criacoes.abrir(_cfg.arenas[id]).item(id).get("size_m", 50))
	return float(Dados.catalogo.item(id).get("size_m", 50))
