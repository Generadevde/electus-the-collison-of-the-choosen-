extends Node3D
## Editor de armas (referência 13): classe e modelo à esquerda, arma girando no centro, atributos à direita.

const CORES := ["", "3fd9c2", "4d8dff", "a25bff", "ff5a4a", "ff9a2e", "ffd84a", "62d84e", "f2f4f7"]

var ed: EdicaoArma
var _giro: Node3D
var _ui: Control
var _modelos: HBoxContainer
var _atributos: VBoxContainer
var _resumo: Label
var _aviso: Label


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Sessao.arma == null:
		Sessao.arma = EdicaoArma.nova("Minha arma")
	ed = Sessao.arma
	if DisplayServer.get_name() != "headless":
		var a := Arena.new()
		add_child(a)
		a.montar(Dados.catalogo.mapa("map.patio"))
	var cam := Camera3D.new()
	cam.fov = 40
	cam.position = Vector3(0, 1.7, 4.2)
	add_child(cam)
	var at := CameraAttributesPractical.new()
	at.dof_blur_far_enabled = true
	at.dof_blur_far_distance = 6.0
	at.dof_blur_far_transition = 4.0
	at.dof_blur_amount = 0.08
	cam.attributes = at
	_giro = Node3D.new()
	_giro.position = Vector3(0, 1.75, 0)
	add_child(_giro)
	_montar_ui()
	_tudo()
	Fotografo.se_pedido(self, Opcoes.ler())


func _process(delta: float) -> void:
	_giro.rotate_y(delta * 0.8)


func _montar_ui() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.theme = Estilo.tema()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(_ui)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(Estilo.rotulo("⚔   Editor de armas", 30))
	var nome := LineEdit.new()
	nome.text = ed.arma.name
	nome.max_length = 30
	nome.text_changed.connect(ed.renomear)
	v.add_child(nome)
	var g := ButtonGroup.new()
	for c in ed.doc.weapon_classes:
		var b := Estilo.botao(c.name, func(): ed.trocar_classe(c.id); _tudo())
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = c.id == ed.arma.get("class")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = c.text
		b.icon = Estilo.icone(c.models[0])
		b.expand_icon = true
		b.custom_minimum_size = Vector2(330, 54)
		v.add_child(b)
	v.add_child(Estilo.rotulo("Modelo", 18, Color(0.65, 0.72, 0.74)))
	_modelos = HBoxContainer.new()
	v.add_child(_modelos)
	v.add_child(Estilo.rotulo("Cor", 18, Color(0.65, 0.72, 0.74)))
	var cores := HBoxContainer.new()
	cores.add_theme_constant_override("separation", 5)
	for c in CORES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(32, 32)
		b.tooltip_text = "Original" if c == "" else "#" + c
		for e in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(e, Estilo.caixa(Color(c) if c != "" else Color(0.3, 0.32, 0.34), Color.WHITE, 2 if e == "hover" else 0, 6, 2))
		b.text = "×" if c == "" else ""
		b.pressed.connect(_por_cor.bind(c))
		cores.add_child(b)
	v.add_child(cores)
	var ops := [["Padrão", ""]]
	var atual := ""
	for x in ed.doc.vfx:
		if x.base == "impacto":
			ops.append([x.name, x.id])
			if ed.arma.get("vfx", []).has(x.id):
				atual = x.id
	v.add_child(Estilo.escolha("Impacto", ops, atual, func(x): EdicaoMagia.trocar_vfx(ed.arma, ed.doc, "impacto", x); ed.salvo = false))
	_fixar(Estilo.painel([v]), Control.PRESET_CENTER_LEFT)
	var d := VBoxContainer.new()
	d.add_theme_constant_override("separation", 10)
	_atributos = VBoxContainer.new()
	d.add_child(_atributos)
	_resumo = Estilo.rotulo("", 19)
	d.add_child(_resumo)
	_fixar(Estilo.painel([d]), Control.PRESET_CENTER_RIGHT)
	var b := VBoxContainer.new()
	_aviso = Estilo.rotulo("", 18)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(_aviso)
	var linha := HBoxContainer.new()
	linha.add_child(Estilo.botao("Salvar", salvar, 170))
	linha.add_child(Estilo.principal("▶   Testar", testar, 190))
	linha.add_child(Estilo.botao("Sair", _sair, 110))
	b.add_child(linha)
	_fixar(Estilo.painel([b]), Control.PRESET_CENTER_BOTTOM)


func _fixar(p: Control, onde: int) -> void:
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.set_anchors_and_offsets_preset(onde, Control.PRESET_MODE_MINSIZE, 40)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN if onde == Control.PRESET_CENTER_RIGHT else Control.GROW_DIRECTION_END if onde == Control.PRESET_CENTER_LEFT else Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN if onde == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_BOTH
	_ui.add_child(p)


func _por_cor(c: String) -> void:
	if c == "":
		ed.arma.erase("color")
	else:
		ed.arma.color = "#" + c
	ed.salvo = false
	_mostrar()


func _tudo() -> void:
	for n in _modelos.get_children() + _atributos.get_children():
		n.queue_free()
	for m in ed.classe().models:
		var b := Button.new()
		b.icon = Estilo.icone(m)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(104, 92)
		b.pressed.connect(func(): ed.arma.model = m; ed.salvo = false; _mostrar())
		_modelos.add_child(b)
	_atributos.add_child(Estilo.marcar("Modo livre (sem limites)", ed.arma.get("balance") == "livre", func(x): ed.modo_livre(x); _tudo.call_deferred()))
	if ed.arma.get("kind", "melee") == "melee":
		_atributos.add_child(Estilo.marcar("Acerta todos na área (desligado: um alvo só)", Regras.em_area(ed.arma), func(x): ed.arma.hits = "area" if x else "single"; ed.salvo = false; _mostrar()))
	for c in EdicaoArma.CAMPOS:
		var f := ed.faixa(c[0])
		if f[0] != f[1]:
			_atributos.add_child(Estilo.deslizador(c[1], f[0], f[1], c[2], ed.arma[c[0]], func(x): ed.definir(c[0], x); _resumir(), c[3]))
	_mostrar()


func _mostrar() -> void:
	for n in _giro.get_children():
		n.free()
	if DisplayServer.get_name() != "headless":
		var a := Aparencia.no_da_arma(ed.arma)
		var piv := Node3D.new()
		piv.rotation_degrees.z = -18
		_giro.add_child(piv)
		piv.add_child(a)
		var cx := AABB()
		for m in a.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = piv.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
			cx = b if cx.size == Vector3.ZERO else cx.merge(b)
		a.position = -cx.get_center()
		piv.scale = Vector3.ONE * 1.5 / maxf(cx.size[cx.get_longest_axis_index()], 0.1)
	_resumir()


func _resumir() -> void:
	var c := ed.classe()
	var e := EdicaoArma.problemas(ed.arma, c)
	var golpes := ceili(100.0 / ed.arma.damage)
	var total: float = ed.arma.windup_s + ed.arma.active_s + ed.arma.recovery_s
	_resumo.text = "Dano por segundo   %.1f%s\nGolpe completo   %.2f s\nElimina 100 de vida em %d golpes" % [EdicaoArma.dps(ed.arma), "" if ed.arma.get("balance") == "livre" else " de %.0f" % c.dps_max, total, golpes]
	_resumo.modulate = Color(1, 0.6, 0.5) if not e.is_empty() else Color.WHITE
	_avisar("Dano por segundo acima do modo equilibrado" if not e.is_empty() else c.text, not e.is_empty())


func _avisar(t: String, ruim := false) -> void:
	_aviso.text = t
	_aviso.modulate = Color(1, 0.6, 0.5) if ruim else Color.WHITE


func salvar() -> void:
	var e := ed.salvar()
	_avisar("Arma salva" if e.is_empty() else "Não foi salva: " + e[0], not e.is_empty())


func testar() -> void:
	var c := Catalogo.de_dicionario(ed.doc)
	if not c.valido():
		_avisar(c.erros[0], true)
		return
	Dados.catalogo = c
	Sessao.config = Sessao.treino(ed.arma.id)
	Sessao.volta = "res://scenes/EditorArma.tscn"
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _sair() -> void:
	if not ed.salvo:
		ed.salvo = true
		_avisar("Há mudanças sem salvar. Clique em Sair de novo para descartar.", true)
		return
	Sessao.arma = null
	get_tree().change_scene_to_file("res://scenes/Menu.tscn")
