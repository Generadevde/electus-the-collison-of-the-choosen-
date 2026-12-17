class_name EditorBase
extends Node3D
## Palco e peças comuns dos editores de magia e de efeito: Pátio ao fundo, personagem de demonstração e painéis.

const CORES := ["a25bff", "4d8dff", "40e0ff", "3fd9c2", "62d84e", "ffd84a", "ff9a2e", "ff5a4a", "ff6fb5", "f2f4f7"]

var ui: Control
var aviso: Label
var boneco: Node3D
var palco: Node3D
var _relogio := 0.0
var _domo: MeshInstance3D


func montar_palco() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	palco = Node3D.new()
	add_child(palco)
	if DisplayServer.get_name() != "headless":
		var a := Arena.new()
		add_child(a)
		a.montar(Dados.catalogo.mapa("map.patio"))
		boneco = Aparencia.boneco("feiticeira")
		boneco.position = Vector3(-1.3, 0, 14)
		boneco.rotation_degrees.y = 75
		palco.add_child(boneco)
	var cam := Camera3D.new()
	cam.fov = 50
	cam.position = Vector3(0, 2.6, 24)
	cam.rotation_degrees.x = -7
	add_child(cam)
	var camada := CanvasLayer.new()
	add_child(camada)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.theme = Estilo.tema()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(ui)


func fixar(p: Control, onde: int) -> void:
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.set_anchors_and_offsets_preset(onde, Control.PRESET_MODE_MINSIZE, 24)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN if onde == Control.PRESET_TOP_RIGHT else Control.GROW_DIRECTION_END
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN if onde == Control.PRESET_BOTTOM_LEFT else Control.GROW_DIRECTION_END
	ui.add_child(p)


func rodape(nome: String, renomear: Callable, botoes: Array) -> void:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 12)
	var n := LineEdit.new()
	n.text = nome
	n.max_length = 24
	n.custom_minimum_size.x = 300
	n.text_changed.connect(renomear)
	l.add_child(n)
	for b in botoes:
		l.add_child(b)
	aviso = Estilo.rotulo("", 18)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var v := VBoxContainer.new()
	v.add_child(aviso)
	v.add_child(l)
	fixar(Estilo.painel([v]), Control.PRESET_BOTTOM_LEFT)


func avisar(t: String, ruim := false) -> void:
	aviso.text = t
	aviso.modulate = Color(1, 0.6, 0.5) if ruim else Color.WHITE


func cores(atual: Callable) -> Control:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 5)
	for c in CORES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(33, 33)
		for e in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(e, Estilo.caixa(Color(c), Color.WHITE, 2 if e == "hover" else 0, 6, 2))
		b.pressed.connect(func(): atual.call("#" + c))
		l.add_child(b)
	return l


func coluna(titulo: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	v.custom_minimum_size.x = 400
	v.add_child(Estilo.rotulo(titulo, 26))
	return v


static func esvaziar(v: Node, pular := 1) -> void:
	for n in v.get_children().slice(pular):
		n.queue_free()


## Mostra uma base no palco. O domo fica preso ao personagem pelo tempo pedido.
func demonstrar(base: String, cor: Color, tam: float, dur: float, raio := 2.0, arma := {}) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var de := boneco.position + Vector3(0.5, 1.0, 0)
	match base:
		"projetil":
			var p := Efeitos.corpo_projetil(arma if not arma.is_empty() else {"model": "cajado"})
			palco.add_child(p)
			p.position = de
			p.rotation_degrees.y = -90
			var tw := p.create_tween()
			tw.tween_property(p, "position", de + Vector3(2.5, 0, 0), 0.45)
			tw.tween_callback(p.queue_free)
		"impacto":
			Efeitos.explosao(palco, Vector3(1.7, 1.0, 14), cor, raio * tam, dur)
		"area":
			Efeitos.area(palco, boneco.position, cor, raio, tam, dur)
		"aura":
			if is_instance_valid(_domo):
				_domo.queue_free()
			_domo = Efeitos.domo(cor, tam)
			_domo.position += boneco.position
			palco.add_child(_domo)
			_domo.create_tween().tween_callback(_domo.queue_free).set_delay(1.6 * dur)


func sair(salvo: bool) -> bool:
	if not salvo:
		avisar("Há mudanças sem salvar. Clique em Sair de novo para descartar.", true)
		return false
	get_tree().change_scene_to_file("res://scenes/Menu.tscn")
	return true
