extends Node3D
## Editor de arena (referência 08): paleta à esquerda, ferramentas no topo, Salvar e Testar embaixo.

const CATEGORIAS := [["▭   Arena e materiais", "arena"], ["⛰   Terreno", "terreno"], ["✎   Pintar o chão", "pintar"], ["≈   Água", "agua"], ["▦   Estruturas", "estrutura"], ["▣   Objetos", "cobertura"], ["♣   Natureza", "natureza"],
	["✦   Decoração", "decoracao"], ["◆   Loot", "loot"], ["⚑   Inícios", "inicio"], ["☁   Clima", "clima"]]
const PINCEIS := [["Elevar", "elevar"], ["Rebaixar", "rebaixar"], ["Suavizar", "suavizar"], ["Nivelar", "nivelar"]]

var ed: EdicaoArena
var arena: Arena
var cam: Camera3D
var _foco := Vector3.ZERO
var _yaw := 0.6
var _pitch := -0.85
var _dist := 34.0
var _categoria := "estrutura"
var _por := ""               ## módulo, "inicio" ou tabela de loot a colocar
var _pincel := ""
var _raio := 4.0
var _forca := 0.35
var _alvo := 0.0
var _pintando := false
var _raio_agua := 6.0
var _rio: PackedVector2Array = []     ## pontos do rio sendo traçado (arrastando)
var _arrastando := false
var _marcas: Node3D
var _cursor: MeshInstance3D
var _ui: Control
var _lista: GridContainer
var _ajustes: VBoxContainer
var _aviso: Label
var _nome: LineEdit
static var _miniaturas := {}


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Sessao.edicao == null:
		Sessao.edicao = EdicaoArena.nova("Minha arena")
	ed = Sessao.edicao
	arena = Arena.new()
	add_child(arena)
	ed.mapa.terrain = ed.relevo.para_dados()
	arena.montar(ed.mapa)
	arena.relevo = ed.relevo
	cam = Camera3D.new()
	cam.fov = 55
	cam.far = 900
	add_child(cam)
	if not ed.camera.is_empty():
		_foco = ed.camera.foco
		_yaw = ed.camera.yaw
		_pitch = ed.camera.pitch
		_dist = ed.camera.dist
	_marcas = Node3D.new()
	add_child(_marcas)
	_cursor = _anel(1.0, Color(0.3, 1.0, 0.88, 0.8))
	add_child(_cursor)
	_montar_ui()
	_abrir("estrutura")
	_atualizar()
	Fotografo.se_pedido(self, Opcoes.ler())
	if DisplayServer.get_name() != "headless":
		_gerar_miniaturas()


func _anel(raio: float, cor: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = raio * 0.9
	t.outer_radius = raio
	t.rings = 48
	t.ring_segments = 6
	m.mesh = t
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = cor
	mat.no_depth_test = true
	m.material_override = mat
	return m


# --- Interface ---

func _montar_ui() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.theme = Estilo.tema()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(_ui)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_nome = LineEdit.new()
	_nome.text = ed.doc.creation.name
	_nome.max_length = 40
	_nome.text_changed.connect(ed.renomear)
	_nome.text_submitted.connect(func(_t): _nome.release_focus())
	v.add_child(_nome)
	var grupo := ButtonGroup.new()
	for c in CATEGORIAS:
		var b := Estilo.botao(c[0], _abrir.bind(c[1]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(290, 40)
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = c[1] == _categoria
		v.add_child(b)
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var dentro := VBoxContainer.new()
	dentro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ajustes = VBoxContainer.new()
	dentro.add_child(_ajustes)
	_lista = GridContainer.new()
	_lista.columns = 2
	dentro.add_child(_lista)
	rolagem.add_child(dentro)
	v.add_child(rolagem)
	var esq := Estilo.painel([v])
	esq.mouse_filter = Control.MOUSE_FILTER_STOP
	esq.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE, Control.PRESET_MODE_MINSIZE, 14)
	_ui.add_child(esq)
	var topo := HBoxContainer.new()
	for b in [["↶", "Desfazer (Ctrl+Z)", func(): _mudou(ed.desfazer())], ["↷", "Refazer (Ctrl+Y)", func(): _mudou(ed.refazer())],
			["⟲", "Girar 45° (Q)", func(): ed.girar(45); _mudou()], ["⟳", "Girar −45° (R)", func(): ed.girar(-45); _mudou()],
			["−", "Diminuir", func(): ed.escalar(1 / 1.1); _mudou()], ["+", "Aumentar", func(): ed.escalar(1.1); _mudou()],
			["⧉", "Duplicar (Ctrl+D)", func(): ed.duplicar(); _mudou()], ["✕", "Apagar (Delete)", func(): ed.apagar(); _mudou()]]:
		var bt := Estilo.botao(b[0], b[2], 50)
		bt.tooltip_text = b[1]
		bt.focus_mode = Control.FOCUS_NONE
		topo.add_child(bt)
	var gr := Estilo.marcar("Encaixar na grade", ed.encaixe, func(x): ed.encaixe = x)
	gr.focus_mode = Control.FOCUS_NONE
	topo.add_child(gr)
	_fixar(Estilo.painel([topo]), Control.PRESET_CENTER_TOP)
	var base := VBoxContainer.new()
	_aviso = Estilo.rotulo("", 18)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	base.add_child(_aviso)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_child(Estilo.botao("Salvar", salvar, 150))
	linha.add_child(Estilo.botao("Verificar", verificar, 150))
	var t := Estilo.botao("▶   Testar", testar, 170)
	t.add_theme_stylebox_override("normal", Estilo.caixa(Color(0.12, 0.45, 0.40), Estilo.DESTAQUE, 1))
	linha.add_child(t)
	linha.add_child(Estilo.botao("Sair", _sair, 110))
	base.add_child(linha)
	_fixar(Estilo.painel([base]), Control.PRESET_CENTER_BOTTOM)
	avisar("Botão direito gira a câmera · botão do meio ou WASD move · roda aproxima")


func _fixar(p: Control, onde: int) -> void:
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.set_anchors_and_offsets_preset(onde, Control.PRESET_MODE_MINSIZE, 14)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if onde == Control.PRESET_CENTER_BOTTOM:
		p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ui.add_child(p)


func avisar(t: String, ruim := false) -> void:
	_aviso.text = t
	_aviso.modulate = Color(1.0, 0.6, 0.5) if ruim else Color.WHITE


func _abrir(cat: String) -> void:
	_categoria = cat
	_por = ""
	_pincel = ""
	for n in _lista.get_children() + _ajustes.get_children():
		n.queue_free()
	var g := ButtonGroup.new()
	g.allow_unpress = true
	match cat:
		"terreno":
			for p in PINCEIS:
				_opcao(p[0], g, func(x): _pincel = p[1] if x else "")
			_ajustes.add_child(Estilo.deslizador("Raio", 1.5, 12, 0.5, _raio, func(x): _raio = x, "%.1f m"))
			_ajustes.add_child(Estilo.deslizador("Força", 0.05, 1.0, 0.05, _forca, func(x): _forca = x))
			_ajustes.add_child(Estilo.deslizador("Nivelar em", Relevo.MIN, Relevo.MAX, 0.25, _alvo, func(x): _alvo = x, "%.2f m"))
			for l in _ajustes.get_children():
				if l is HBoxContainer:
					l.add_theme_constant_override("separation", 6)
					l.get_child(0).custom_minimum_size.x = 92
					l.get_child(1).custom_minimum_size.x = 90
		"arena":
			_ajustes.add_child(Estilo.deslizador("Tamanho", 30, EdicaoArena.LADO_MAX, 10, ed.mapa.size_m, func(x):
				var saiu := ed.redimensionar(int(x))
				_mudou()
				if saiu > 0:
					avisar("%d peças ficaram fora e saíram (Ctrl+Z desfaz)" % saiu, true), "%.0f m"))
			_ajustes.add_child(Estilo.escolha("Borda", [["Muro", "muro"], ["Montanhas", "montanha"]], ed.mapa.border, func(x): ed.definir_piso("border", x); _mudou()))
			_ajustes.add_child(Estilo.rotulo("Materiais (cores)", 18, Color(0.65, 0.72, 0.74)))
			for c in EdicaoArena.CORES:
				var l := HBoxContainer.new()
				var r := Estilo.rotulo(c[0], 18)
				r.custom_minimum_size.x = 130
				l.add_child(r)
				var cp := ColorPickerButton.new()
				cp.color = ed.cor(c[1])
				cp.edit_alpha = false
				cp.custom_minimum_size = Vector2(120, 34)
				cp.popup_closed.connect(func(): ed.definir_cor(c[1], cp.color); _mudou())
				l.add_child(cp)
				_ajustes.add_child(l)
			_ajustes.add_child(Estilo.botao("Cores padrão", func(): ed.marcar(); ed.mapa.erase("ground"); ed.remontar = true; _mudou(); _abrir.call_deferred("arena")))
		"pintar":
			for k in Relevo.TINTAS.size():
				var b := _opcao(Relevo.TINTAS[k], g, func(x): _pincel = "tinta:%d" % k if x else "")
				if k > 0:
					b.icon = _amostra(ed.cor(["", "soil", "sand", "stone", ""][k]) if k < 4 else Color(0.88, 0.91, 0.96))
			_ajustes.add_child(Estilo.deslizador("Raio", 1.0, 12, 0.5, _raio, func(x): _raio = x, "%.1f m"))
		"agua":
			_opcao("Lago (clique)", g, func(x): _por = "agua:lake" if x else "")
			_opcao("Rio (arraste)", g, func(x): _por = "agua:river" if x else "")
			_opcao("Apagar água", g, func(x): _por = "agua:apagar" if x else "")
			_ajustes.add_child(Estilo.deslizador("Raio / largura", 1.5, 40, 0.5, _raio_agua, func(x): _raio_agua = x, "%.1f m"))
			var mar := HBoxContainer.new()
			for lado in ["norte", "sul", "leste", "oeste"]:
				mar.add_child(Estilo.botao("Mar " + lado, func(): ed.adicionar_agua({"kind": "sea", "side": lado, "center_xz": [0, 0], "radius_m": snappedf(_raio_agua, 0.5), "level_m": -0.4}); _praia(lado); _mudou(), 0))
			_ajustes.add_child(mar)
			_ajustes.add_child(Estilo.rotulo("O mar ocupa a faixa do lado escolhido (largura = raio) e segue até o horizonte. O fundo é escavado sozinho.", 15, Color(0.65, 0.72, 0.74)))
		"loot":
			for t in Dados.catalogo.lista("loot_tables"):
				_opcao(String(t.id).trim_prefix("loot.").capitalize(), g, func(x): _por = t.id if x else "")
		"clima":
			g.allow_unpress = false
			for w in Dados.catalogo.lista("weathers"):
				var b := _opcao(w.name, g, func(x):
					if x:
						ed.marcar()
						ed.mapa.weather = {"base": w.id}
						_ver_clima()
						_abrir.call_deferred("clima"))
				b.set_pressed_no_signal(ed.mapa.weather.base == w.id)
			if not Dados.catalogo.item(ed.mapa.weather.base).has("cycle"):
				for l in Clima.controles(Dados.catalogo, ed.mapa.weather, func(): ed.salvo = false; _ver_clima()):
					l.add_theme_constant_override("separation", 6)
					l.get_child(0).custom_minimum_size.x = 92
					l.get_child(1).custom_minimum_size.x = 90
					_ajustes.add_child(l)
		"inicio":
			_opcao("Início", g, func(x): _por = "inicio" if x else "")
		_:
			for m in Dados.catalogo.lista("modules"):
				if m.category == cat:
					var b := _opcao(m.name, g, func(x): _por = m.id if x else "")
					b.set_meta("modulo", m.id)
					b.icon = _miniaturas.get(m.id)


## Areia na beira do mar novo, onde o chão ainda não foi pintado.
func _praia(lado: String) -> void:
	var a: Dictionary = ed.mapa.water[-1]
	for z in ed.relevo.n:
		for x in ed.relevo.n:
			var i: int = z * ed.relevo.n + x
			var m := Agua.margem(a, ed.relevo.origem + Vector2(x, z) * ed.relevo.passo, ed.mapa.size_m)
			if m < 5.0 and ed.relevo.tinta[i] == 0:
				ed.relevo.tinta[i] = 2


func _amostra(c: Color) -> ImageTexture:
	var img := Image.create(28, 28, false, Image.FORMAT_RGB8)
	img.fill(c)
	return ImageTexture.create_from_image(img)


func _ver_clima() -> void:
	arena.clima.definir(Clima.resolver(Dados.catalogo, ed.mapa), true)


func _opcao(txt: String, g: ButtonGroup, acao: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.toggle_mode = true
	b.button_group = g
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(140, 112 if _categoria not in ["terreno", "loot", "inicio", "clima", "pintar", "agua", "arena"] else 46)
	b.add_theme_font_size_override("font_size", 14)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.clip_text = true
	b.toggled.connect(acao)
	_lista.add_child(b)
	return b


## Fotografa cada módulo uma vez por sessão, num viewport separado.
func _gerar_miniaturas() -> void:
	if not _miniaturas.is_empty():
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(112, 78)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-45, 30, 0)
	luz.light_energy = 1.6
	vp.add_child(luz)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(c)
	for m in Dados.catalogo.lista("modules"):
		var raiz := Node3D.new()
		vp.add_child(raiz)
		var caixa := AABB()
		for p in Aparencia.MODULOS.get(String(m.id).trim_prefix("module."), []):
			var t := Transform3D.IDENTITY
			if p.size() > 1:
				t = Transform3D(Basis(Vector3.UP, deg_to_rad(p[2])).scaled_local(p[3]), p[1])
			for par in LotePecas.malhas(p[0]):
				var mi := MeshInstance3D.new()
				mi.mesh = par[0]
				mi.transform = t * par[1]
				raiz.add_child(mi)
				var a: AABB = mi.transform * mi.mesh.get_aabb()
				caixa = a if caixa.size == Vector3.ZERO else caixa.merge(a)
		c.size = maxf(caixa.size.length() * 0.85, 0.5)
		c.position = caixa.get_center() + Vector3(0.7, 0.55, 1.0).normalized() * 30.0
		c.look_at(caixa.get_center())
		for i in 2:
			await RenderingServer.frame_post_draw
		_miniaturas[m.id] = ImageTexture.create_from_image(vp.get_texture().get_image())
		raiz.free()
		for b in _lista.get_children():
			if b.get_meta("modulo", "") == m.id:
				b.icon = _miniaturas[m.id]
	vp.queue_free()


# --- Câmera e ponteiro ---

func _process(delta: float) -> void:
	if not _nome.has_focus() and not Input.is_key_pressed(KEY_CTRL):
		var e := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
		_foco += Basis(Vector3.UP, _yaw) * Vector3(e.x, 0, e.y) * _dist * delta
	var lim: float = ed.mapa.size_m / 2.0
	_foco = _foco.clamp(Vector3(-lim, 0, -lim), Vector3(lim, 0, lim))
	var b := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch)
	cam.global_transform = Transform3D(b, _foco + b.z * _dist)
	var p := _chao(get_viewport().get_mouse_position())
	_cursor.visible = p != Vector3.INF and (_pincel != "" or _por != "") and get_viewport().gui_get_hovered_control() == null
	if _cursor.visible:
		_cursor.position = p + Vector3.UP * 0.1
		_cursor.scale = Vector3.ONE * (_raio if _pincel != "" else _raio_agua if _por.begins_with("agua:") else 1.0)
	if _pintando and p != Vector3.INF and _pincel.begins_with("tinta:"):
		if ed.relevo.pintar(Vector2(p.x, p.z), _raio, int(_pincel.trim_prefix("tinta:"))):
			arena.atualizar_malha_relevo()
	elif _pintando and p != Vector3.INF:
		var f := _forca * delta * (6.0 if _pincel in ["elevar", "rebaixar"] else 8.0)
		if ed.relevo.pincelar(Vector2(p.x, p.z), _raio, f, _pincel, _alvo):
			arena.atualizar_malha_relevo()
	if not _rio.is_empty() and p != Vector3.INF and Vector2(p.x, p.z).distance_to(_rio[_rio.size() - 1]) > 3.0 and _rio.size() < 60:
		_rio.append(Vector2(p.x, p.z))


## Ponto do relevo sob o ponteiro; caminha pelo raio e refina. INF se não houver.
func _chao(tela: Vector2) -> Vector3:
	var o := cam.project_ray_origin(tela)
	var d := cam.project_ray_normal(tela)
	var ant := 0.0
	var t := 0.0
	while t < maxf(200.0, _dist * 4.0):
		var p := o + d * t
		if p.y <= ed.relevo.altura(Vector2(p.x, p.z)):
			for i in 8:
				var m := (ant + t) / 2.0
				p = o + d * m
				if p.y <= ed.relevo.altura(Vector2(p.x, p.z)):
					t = m
				else:
					ant = m
			var lim: float = ed.mapa.size_m / 2.0
			return p if absf(p.x) <= lim and absf(p.z) <= lim else Vector3.INF
		ant = t
		t += 0.5
	return Vector3.INF


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		if ev.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_yaw -= ev.relative.x * 0.006
			_pitch = clampf(_pitch - ev.relative.y * 0.006, -1.5, -0.15)
		elif ev.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			_foco += Basis(Vector3.UP, _yaw) * Vector3(-ev.relative.x, 0, -ev.relative.y) * _dist * 0.0016
		elif _arrastando:
			var p := _chao(ev.position)
			if p != Vector3.INF:
				ed.mover(Vector2(p.x, p.z))
				_atualizar()
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist = maxf(_dist * 0.9, 6.0)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist = minf(_dist * 1.1, maxf(80.0, ed.mapa.size_m * 0.8))
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			_clique(ev.pressed, ev.position)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		_tecla(ev)


func _clique(baixo: bool, tela: Vector2) -> void:
	if not baixo:
		if not _rio.is_empty():
			var pts := _rio
			_rio = PackedVector2Array()
			if pts.size() >= 2:
				var nivel := INF
				for q in pts:
					nivel = minf(nivel, ed.relevo.altura(q))
				ed.adicionar_agua({"kind": "river", "center_xz": [snappedf(pts[0].x, 0.01), snappedf(pts[0].y, 0.01)], "radius_m": snappedf(_raio_agua, 0.5),
					"level_m": snappedf(nivel - 0.3, 0.01), "path_xz": Array(pts).map(func(q): return [snappedf(q.x, 0.01), snappedf(q.y, 0.01)])})
				_mudou()
			else:
				avisar("Arraste para traçar o rio", true)
		if _pintando:
			_pintando = false
			arena.atualizar_colisao_relevo()
			_atualizar()
		_arrastando = false
		return
	_nome.release_focus()
	var p := _chao(tela)
	if p == Vector3.INF:
		return
	var xz := Vector2(p.x, p.z)
	if _pincel != "":
		ed.marcar()
		_pintando = true
	elif _por == "agua:lake":
		ed.adicionar_agua({"kind": "lake", "center_xz": ed.ajustar(xz), "radius_m": snappedf(_raio_agua, 0.5), "level_m": snappedf(ed.relevo.altura(xz) - 0.3, 0.01)})
		_mudou()
		return
	elif _por == "agua:river":
		_rio = PackedVector2Array([xz])
		return
	elif _por == "agua:apagar":
		_mudou(ed.apagar_agua_em(xz))
		return
	elif _por == "inicio":
		ed.adicionar_inicio(xz)
	elif _por.begins_with("loot."):
		ed.adicionar_loot(xz, _por)
	elif _por != "":
		var giro: float = ed.mapa.modules[ed.sel.i].rot_deg if ed.sel.get("tipo") == "modulo" else 0.0
		ed.adicionar_modulo(_por, xz, giro)
	else:
		ed.sel = _sob(tela, xz)
		if not ed.sel.is_empty():
			ed.marcar()
			_arrastando = true
	_atualizar()


func _sob(tela: Vector2, xz: Vector2) -> Dictionary:
	var o := cam.project_ray_origin(tela)
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + cam.project_ray_normal(tela) * 200.0, 1))
	if r and r.collider.has_meta("modulo"):
		return {"tipo": "modulo", "i": r.collider.get_meta("modulo")}
	return ed.perto_de(xz)


func _tecla(ev: InputEventKey) -> void:
	if ev.ctrl_pressed:
		match ev.keycode:
			KEY_Z: _mudou(ed.desfazer())
			KEY_Y: _mudou(ed.refazer())
			KEY_D:
				ed.duplicar()
				_mudou()
			KEY_S: salvar()
		return
	match ev.keycode:
		KEY_DELETE:
			ed.apagar()
			_mudou()
		KEY_Q:
			ed.girar(45)
			_mudou()
		KEY_R:
			ed.girar(-45)
			_mudou()
		KEY_ESCAPE:
			ed.sel = {}
			_abrir(_categoria)
			_atualizar()


func _mudou(sim := true) -> void:
	if sim and ed.remontar:
		ed.remontar = false
		ed.mapa.terrain = ed.relevo.para_dados()
		arena.montar(ed.mapa)
		arena.relevo = ed.relevo
	if sim:
		arena.atualizar_malha_relevo()
		arena.atualizar_colisao_relevo()
		_atualizar()
		_ver_clima()


func _atualizar() -> void:
	arena.atualizar_modulos()
	for n in _marcas.get_children():
		n.free()
	for tipo in ["inicio", "loot", "modulo"]:
		var l := ed.lista_de(tipo)
		for i in l.size():
			var ativo: bool = ed.sel.get("tipo") == tipo and ed.sel.i == i
			if tipo == "modulo" and not ativo:
				continue
			var p: Array = l[i] if l[i] is Array else l[i].pos_xz
			var pos := Vector3(p[0], ed.relevo.altura(Vector2(p[0], p[1])) + 0.12, p[1])
			var cor := Color(0.3, 1.0, 0.88) if tipo == "inicio" else Color(1.0, 0.78, 0.3) if tipo == "loot" else Color(1, 1, 1)
			var a := _anel(1.6 if tipo == "modulo" else 0.8, Color(1, 1, 1) if ativo else cor)
			a.position = pos
			_marcas.add_child(a)
			if tipo != "modulo":
				var r := Label3D.new()
				r.text = "⚑ %d" % (i + 1) if tipo == "inicio" else "◆ " + String(l[i].table).trim_prefix("loot.")
				r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				r.no_depth_test = true
				r.font_size = 56
				r.pixel_size = 0.012
				r.outline_size = 14
				r.modulate = cor
				r.position = pos + Vector3.UP * 1.6
				_marcas.add_child(r)


# --- Salvar, verificar e testar ---

func salvar() -> void:
	var e := ed.salvar()
	avisar("Arena salva" if e.is_empty() else "Não foi salva: " + e[0], not e.is_empty())


func _problemas() -> PackedStringArray:
	var e := ed.fechar()
	if e.is_empty():
		arena.cozer_navegacao()
		await arena.navegacao_pronta()
		e = arena.inalcancaveis()
	return e


func verificar() -> void:
	avisar("Verificando…")
	var e: PackedStringArray = await _problemas()
	avisar("Tudo certo: inícios e loot se alcançam a pé" if e.is_empty() else "\n".join(e.slice(0, 4)), not e.is_empty())


func testar() -> void:
	var e: PackedStringArray = await _problemas()
	if not e.is_empty():
		avisar("\n".join(e.slice(0, 4)), true)
		return
	ed.camera = {"foco": _foco, "yaw": _yaw, "pitch": _pitch, "dist": _dist}
	Dados.catalogo = Catalogo.de_dicionario(ed.doc)
	Sessao.config = ed.config_teste()
	Sessao.volta = "res://scenes/EditorArena.tscn"
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _sair() -> void:
	if not ed.salvo:
		ed.salvo = true
		avisar("Há mudanças sem salvar. Clique em Sair de novo para descartar.", true)
		return
	Sessao.edicao = null
	get_tree().change_scene_to_file("res://scenes/Menu.tscn")
