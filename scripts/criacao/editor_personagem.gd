extends Node3D
## Editor de personagens (referência 14): abas à esquerda, personagem girando no centro, opções à direita, nome e botões embaixo.

const ABAS := ["Aparência", "Atributos", "Equipamentos", "Magias", "Comportamento"]
const CORES := ["", "c0392b", "e67e22", "f1c40f", "27ae60", "16a39a", "2f6fd0", "8e44ad", "e84393", "f2f4f7", "3a3f46"]
const TEXTOS_PERFIL := {"profile.agressivo": "Busca combate direto e pressiona.", "profile.cauteloso": "Evita riscos e preserva recursos.",
	"profile.cacador": "Segue pistas e persegue alvos.", "profile.suporte": "Protege e acompanha os aliados."}

var ed: EdicaoPersonagem
var aba := 0
var _giro: Node3D
var _ui: Control
var _direita: VBoxContainer
var _aviso: Label
var _erro_ficha: Label


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Sessao.personagem == null:
		Sessao.personagem = EdicaoPersonagem.nova("Meu personagem")
	ed = Sessao.personagem
	var tela := DisplayServer.get_name() != "headless"
	if tela:
		var a := Arena.new()
		add_child(a)
		a.montar(Dados.catalogo.mapa("map.patio"))
		var base: Node3D = (load(Aparencia.M + "floor_foundation_allsides.gltf.glb") as PackedScene).instantiate()
		base.scale = Vector3(0.9, 0.12, 0.9)
		base.position = Vector3(0, 0, 14)
		add_child(base)
	var cam := Camera3D.new()
	cam.fov = 38
	cam.position = Vector3(0, 1.35, 18.2)
	cam.rotation_degrees.x = -3
	add_child(cam)
	_giro = Node3D.new()
	_giro.position = Vector3(0, 0.24, 14)
	add_child(_giro)
	_montar_ui()
	_mostrar_modelo()
	_mostrar_aba()
	Fotografo.se_pedido(self, Opcoes.ler())


func _process(d: float) -> void:
	_giro.rotate_y(d * 0.5)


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
	v.add_child(Estilo.rotulo("Criação de personagem", 28))
	var g := ButtonGroup.new()
	for i in ABAS.size():
		var b := Estilo.botao(ABAS[i], func(): aba = i; _mostrar_aba(), 300)
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = i == aba
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 56
		v.add_child(b)
	_fixar(Estilo.painel([v]), Control.PRESET_CENTER_LEFT)
	_direita = VBoxContainer.new()
	_direita.custom_minimum_size.x = 430
	_direita.add_theme_constant_override("separation", 10)
	_fixar(Estilo.painel([_direita]), Control.PRESET_CENTER_RIGHT)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	var nome := LineEdit.new()
	nome.text = ed.ficha.name
	nome.max_length = 24
	nome.custom_minimum_size.x = 320
	nome.text_changed.connect(ed.renomear)
	linha.add_child(nome)
	linha.add_child(Estilo.botao("Sair", _sair, 110))
	linha.add_child(Estilo.botao("▶   Testar", testar, 170))
	linha.add_child(Estilo.principal("Salvar", salvar, 170))
	_aviso = Estilo.rotulo("", 18)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := VBoxContainer.new()
	b.add_child(_aviso)
	b.add_child(linha)
	_fixar(Estilo.painel([b]), Control.PRESET_CENTER_BOTTOM)


func _fixar(p: Control, onde: int) -> void:
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.set_anchors_and_offsets_preset(onde, Control.PRESET_MODE_MINSIZE, 36)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN if onde == Control.PRESET_CENTER_RIGHT else Control.GROW_DIRECTION_END if onde == Control.PRESET_CENTER_LEFT else Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN if onde == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_BOTH
	_ui.add_child(p)


func _mostrar_modelo() -> void:
	for n in _giro.get_children():
		n.free()
	if DisplayServer.get_name() == "headless":
		return
	var m := Aparencia.boneco(ed.ficha.model, ed.ficha.colors, Catalogo.de_dicionario(ed.doc).arma(ed.ficha.weapons[0]) if not ed.ficha.weapons.is_empty() else {})
	_giro.add_child(m)


func _mostrar_aba() -> void:
	for n in _direita.get_children():
		n.queue_free()
	_direita.add_child(Estilo.rotulo(ABAS[aba], 26))
	_erro_ficha = null
	match aba:
		0: _aba_aparencia()
		1: _aba_atributos()
		2: _aba_lista("weapons", ed.doc.weapons.filter(func(w): return w.id != ed.doc.combat.unarmed_weapon and not w.has("reserved")), 2, "Até duas armas. Nos modos de saque todos começam sem arma.")
		3: _aba_lista("spells", ed.doc.spells.filter(func(m): return not m.has("reserved")), 3, "Até três magias, nas teclas Q, F e G.")
		4: _aba_comportamento()


func _aba_aparencia() -> void:
	var nomes := Aparencia.PERSONAGENS.keys().map(func(k): return [String(k).replace("_", " ").capitalize(), k])
	_direita.add_child(Estilo.escolha("Corpo", nomes, ed.ficha.model, func(x): ed.ficha.model = x; ed.salvo = false; _mostrar_modelo()))
	for parte in [["Roupa", "cloth"], ["Armadura e metal", "metal"]]:
		_direita.add_child(Estilo.rotulo(parte[0], 18, Color(0.65, 0.72, 0.74)))
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 5)
		for c in CORES:
			var b := Button.new()
			b.custom_minimum_size = Vector2(34, 34)
			b.tooltip_text = "Original" if c == "" else "#" + c
			for e in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(e, Estilo.caixa(Color(c) if c != "" else Color(0.3, 0.32, 0.34), Color.WHITE, 2 if e == "hover" else 0, 6, 2))
			b.text = "×" if c == "" else ""
			b.pressed.connect(func(): ed.cor(parte[1], c); _mostrar_modelo())
			l.add_child(b)
		_direita.add_child(l)


func _aba_atributos() -> void:
	_direita.add_child(Estilo.marcar("Ficha livre (sem limites)", ed.ficha.sheet == "livre", func(x): ed.ficha_livre(x); _mostrar_aba.call_deferred()))
	for c in EdicaoPersonagem.CAMPOS:
		var f := ed.faixa(c[0])
		_direita.add_child(Estilo.deslizador(c[1], f[0], f[1], c[2], ed.ficha[c[0]], func(x): ed.definir(c[0], x); _pontos(), c[3]))
	_erro_ficha = Estilo.rotulo("", 18)
	_erro_ficha.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_direita.add_child(_erro_ficha)
	_pontos()


func _pontos() -> void:
	if ed.ficha.sheet == "livre":
		_erro_ficha.text = "Em partidas equilibradas, uma ficha livre entra só com a aparência."
		_erro_ficha.modulate = Color.WHITE
		return
	var p: float = ed.doc.character_rules.points - EdicaoPersonagem.pontos(ed.ficha, ed.doc.character_rules)
	_erro_ficha.text = "Pontos livres: %.1f" % p if p >= -0.001 else "Passou %.1f pontos. Baixe outro atributo para compensar." % -p
	_erro_ficha.modulate = Color.WHITE if p >= -0.001 else Color(1, 0.6, 0.5)


func _aba_lista(campo: String, lista: Array, maximo: int, texto: String) -> void:
	var t := Estilo.rotulo(texto, 17, Color(0.65, 0.72, 0.74))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_direita.add_child(t)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for reg in lista:
		var pos: int = ed.ficha[campo].find(reg.id)
		var b := Estilo.botao(reg.name, func(): ed.alternar(campo, reg.id, maximo); _mostrar_aba.call_deferred(); _mostrar_modelo())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if campo == "weapons":
			b.icon = Estilo.icone(reg.model)
			b.expand_icon = true
		if pos >= 0:
			b.text = "%s   %s" % [["Q", "F", "G"][pos] if campo == "spells" else str(pos + 1), reg.name]
			b.add_theme_stylebox_override("normal", Estilo.caixa(Color(0.12, 0.45, 0.40), Estilo.DESTAQUE, 1))
		b.custom_minimum_size.y = 46
		v.add_child(b)
	var rol := ScrollContainer.new()
	rol.custom_minimum_size.y = minf(lista.size() * 50 + 4, 400)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.add_child(v)
	_direita.add_child(rol)


func _aba_comportamento() -> void:
	for p in ed.doc.bot_profiles:
		var b := Estilo.botao("%s\n%s" % [p.name, TEXTOS_PERFIL.get(p.id, "")], func(): ed.ficha.profile = p.id; ed.salvo = false; _mostrar_aba.call_deferred())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 17)
		if ed.ficha.get("profile") == p.id:
			b.add_theme_stylebox_override("normal", Estilo.caixa(Color(0.12, 0.45, 0.40), Estilo.DESTAQUE, 1))
		_direita.add_child(b)
	_direita.add_child(Estilo.rotulo("Vale quando o personagem joga como bot.", 17, Color(0.65, 0.72, 0.74)))


func _avisar(t: String, ruim := false) -> void:
	_aviso.text = t
	_aviso.modulate = Color(1, 0.6, 0.5) if ruim else Color.WHITE


func salvar() -> void:
	var e := ed.salvar()
	_avisar("Personagem salvo" if e.is_empty() else "Não foi salvo: " + e[0], not e.is_empty())


func testar() -> void:
	var c := Catalogo.de_dicionario(ed.doc)
	if not c.valido():
		_avisar(c.erros[0], true)
		return
	Dados.catalogo = c
	Sessao.config = Sessao.treino()
	var w: Array = ed.ficha.weapons
	Sessao.config.merge({"personagem": ed.ficha.id, "armas": w.duplicate() if not w.is_empty() else ["weapon.punhos"], "magias": true, "regime": "livre"}, true)
	if w.is_empty():
		Sessao.config.armas = [ed.doc.combat.unarmed_weapon]
	Sessao.volta = "res://scenes/EditorPersonagem.tscn"
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _sair() -> void:
	if not ed.salvo:
		ed.salvo = true
		_avisar("Há mudanças sem salvar. Clique em Sair de novo para descartar.", true)
		return
	Sessao.personagem = null
	get_tree().change_scene_to_file("res://scenes/Menu.tscn")
