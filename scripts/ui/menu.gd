extends Node3D
## Menu inicial. Fundo: o Pátio com o personagem. Opções de linha de comando vão direto para a partida.

var _ui: Control
var _painel: Control
var _cfg := {"modo": "battle_royale", "mapa": "map.vale", "bots": 15, "dificuldade": "difficulty.normal", "zona": true, "inicio": "aleatorio", "armas": true, "magias": true, "arenas": {}, "modelo": "cavaleiro"}
var _heroi: Node3D


func _ready() -> void:
	var op := Opcoes.ler()
	for k in ["br", "auto", "so-bots", "duelo", "catalogo"]:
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
	_heroi = (load(Aparencia.PERSONAGENS[modelo]) as PackedScene).instantiate()
	_heroi.scale = Vector3.ONE * Aparencia.ESCALA_PERSONAGEM
	_heroi.position = Vector3(-4.75, 0, 0.5)
	_heroi.rotation_degrees.y = -18
	add_child(_heroi)
	for n in _heroi.find_children("*", "BoneAttachment3D", true, false):
		if String(n.bone_name).begins_with("handslot"):
			for m in n.get_children():
				m.visible = false
			if String(n.bone_name).ends_with("r"):
				n.add_child((load(Aparencia.ARMAS.espada.cena) as PackedScene).instantiate())
	var ap: AnimationPlayer = _heroi.find_children("*", "AnimationPlayer", true, false)[0]
	ap.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
	ap.play("Idle")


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
		bt.custom_minimum_size = Vector2(360, 56)
		bt.add_theme_font_size_override("font_size", 23)
		v.add_child(bt)


func _itens_do_menu() -> Array:
	return [["▶   Jogar", nova_partida], ["⚔   Duelo rápido", _duelo], ["⚒   Criações", criacoes], ["◎   Treinamento", _treinar], ["⚙   Configurações", configuracoes], ["⏻   Sair", func(): get_tree().quit()]]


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


func nova_partida() -> void:
	var cat: Catalogo = Dados.catalogo
	var mapas := cat.lista("maps").filter(func(m): return m.spawns.size() > 2).map(func(m): return [m.name, m.id])
	var arenas := {}
	for c in Criacoes.listar():
		if c.erros.is_empty() and c.tipo == "arena":
			mapas.append(["★ " + c.nome, c.alvo])
			arenas[c.alvo] = c.id
	_cfg.arenas = arenas
	var pers := Aparencia.PERSONAGENS.keys().map(func(k): return [String(k).replace("_", " ").capitalize(), k])
	var ini := Estilo.botao("▶   Iniciar partida", _iniciar)
	ini.add_theme_stylebox_override("normal", Estilo.caixa(Color(0.12, 0.45, 0.40), Estilo.DESTAQUE, 1))
	ini.custom_minimum_size.y = 58
	_abrir_painel("Nova partida", [
		Estilo.escolha("Mapa", mapas, _cfg.mapa, func(x): _cfg.mapa = x),
		Estilo.escolha("Bots", [["3", 3], ["7", 7], ["11", 11], ["15", 15]], _cfg.bots, func(x): _cfg.bots = x),
		Estilo.escolha("Dificuldade", cat.lista("difficulties").map(func(d): return [d.name, d.id]), _cfg.dificuldade, func(x): _cfg.dificuldade = x),
		Estilo.escolha("Personagem", pers, _cfg.modelo, func(x): _cfg.modelo = x; _por_heroi(x)),
		Estilo.escolha("Início", Inicios.MODOS, _cfg.inicio, func(x): _cfg.inicio = x),
		Estilo.marcar("Magias (Q, F, G)", _cfg.magias, func(x): _cfg.magias = x),
		Estilo.marcar("Minhas armas no loot", _cfg.armas, func(x): _cfg.armas = x),
		Estilo.marcar("Zona que fecha", _cfg.zona, func(x): _cfg.zona = x),
		ini])


func _iniciar() -> void:
	Sessao.config = Sessao.battle_royale(_cfg.bots, _cfg.dificuldade, _cfg.zona, _cfg.mapa)
	Sessao.config.modelo = _cfg.modelo
	Sessao.config.inicio = _cfg.inicio
	Sessao.config.magias = _cfg.magias
	Dados.catalogo = Criacoes.catalogo_com(_cfg.arenas.get(_cfg.mapa, ""), _cfg.armas)
	if not Dados.catalogo.valido():
		Dados.recarregar()
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _duelo() -> void:
	Sessao.config = Sessao.PADRAO.duplicate()
	Sessao.config.modelo = _cfg.modelo
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _criar_arena() -> void:
	Sessao.edicao = EdicaoArena.nova("Minha arena")
	get_tree().change_scene_to_file("res://scenes/EditorArena.tscn")


func _criar_arma() -> void:
	Sessao.arma = EdicaoArma.nova("Minha arma")
	get_tree().change_scene_to_file("res://scenes/EditorArma.tscn")


func _treinar() -> void:
	Sessao.config = Sessao.treino()
	Sessao.config.modelo = _cfg.modelo
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func criacoes() -> void:
	var novas := HBoxContainer.new()
	novas.alignment = BoxContainer.ALIGNMENT_CENTER
	novas.add_child(Estilo.principal("+  Nova arena", _criar_arena, 220))
	novas.add_child(Estilo.principal("+  Nova arma", _criar_arma, 220))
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
	_abrir_painel("Criações", [novas, rol], 820)


func _linha_criacao(c: Dictionary) -> Control:
	var l := HBoxContainer.new()
	var ok: bool = c.erros.is_empty()
	var t := Estilo.rotulo("%s  %s" % ["▦" if c.tipo == "arena" else "⚔" if c.tipo == "arma" else "⚠", c.nome], 20, Color.WHITE if ok else Color(1, 0.6, 0.5))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	t.tooltip_text = "" if ok else "\n".join(c.erros.slice(0, 3))
	l.add_child(t)
	if ok:
		l.add_child(Estilo.botao("Abrir", _abrir_criacao.bind(c)))
		l.add_child(Estilo.botao("Duplicar", func(): Criacoes.duplicar(c.id); criacoes()))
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
	if c.tipo == "arena":
		Sessao.edicao = EdicaoArena.de_doc(d)
		get_tree().change_scene_to_file("res://scenes/EditorArena.tscn")
	else:
		Sessao.arma = EdicaoArma.de_doc(d)
		get_tree().change_scene_to_file("res://scenes/EditorArma.tscn")


func configuracoes() -> void:
	_abrir_painel("Configurações", [
		Estilo.deslizador("Volume", 0.0, 1.0, 0.05, Preferencias.obter("volume"), func(x): Preferencias.definir("volume", x)),
		Estilo.deslizador("Mouse", 0.2, 3.0, 0.05, Preferencias.obter("sensibilidade"), func(x): Preferencias.definir("sensibilidade", x)),
		Estilo.marcar("Minimapa", Preferencias.obter("minimapa"), func(x): Preferencias.definir("minimapa", x)),
		Estilo.marcar("Efeitos de cinema", Preferencias.obter("cinema"), func(x): Preferencias.definir("cinema", x)),
		Estilo.marcar("Tela cheia", Preferencias.obter("tela_cheia"), func(x): Preferencias.definir("tela_cheia", x)),
		Estilo.marcar("Sincronia vertical", Preferencias.obter("vsync"), func(x): Preferencias.definir("vsync", x))])
