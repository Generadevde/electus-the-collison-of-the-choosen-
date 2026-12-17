class_name EscolhaInicio
extends Control
## Modo Livre: mapa grande onde o jogador clica para escolher onde nascer.

signal escolhido(p: Vector2)

var _ini: Inicios
var _mapa: Control
var _fundo: Texture2D
var _ponto := Vector2.INF
var _botao: Button
var _aviso: Label


func montar(m: Dictionary) -> void:
	_ini = Inicios.criar(Dados.catalogo, m, RandomNumberGenerator.new())
	_fundo = Minimapa.pintar(m)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.color = Color(0.04, 0.055, 0.065)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	_aviso = Estilo.rotulo("Clique no mapa para escolher onde começar", 24)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_aviso)
	_mapa = Control.new()
	_mapa.custom_minimum_size = Vector2(680, 680)
	_mapa.draw.connect(_desenhar)
	_mapa.gui_input.connect(_clique)
	v.add_child(_mapa)
	_botao = Estilo.botao("Começar aqui", func(): escolhido.emit(_ponto))
	_botao.disabled = true
	v.add_child(_botao)


func _para_tela(p: Vector2) -> Vector2:
	return (p / _ini.mapa.size_m + Vector2.ONE * 0.5) * _mapa.size


func _clique(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = (ev.position / _mapa.size - Vector2.ONE * 0.5) * _ini.mapa.size_m
		var q := _ini.livre_perto(p)
		if q == Vector2.INF:
			_aviso.text = "Não há espaço livre nesse ponto"
			return
		_ponto = q
		_aviso.text = "Os adversários começam longe de você"
		_botao.disabled = false
		_mapa.queue_redraw()


func _desenhar() -> void:
	_mapa.draw_texture_rect(_fundo, Rect2(Vector2.ZERO, _mapa.size), false)
	_mapa.draw_rect(Rect2(Vector2.ZERO, _mapa.size), Estilo.DESTAQUE, false, 2.0)
	for a in _ini.mapa.areas:
		var p := _para_tela(Vector2(a.center_xz[0], a.center_xz[1]))
		_mapa.draw_string_outline(get_theme_default_font(), p - Vector2(90, 0), a.name, HORIZONTAL_ALIGNMENT_CENTER, 180, 16, 6, Color(0, 0, 0, 0.8))
		_mapa.draw_string(get_theme_default_font(), p - Vector2(90, 0), a.name, HORIZONTAL_ALIGNMENT_CENTER, 180, 16)
	if _ponto != Vector2.INF:
		var o := _para_tela(_ponto)
		_mapa.draw_circle(o, 7, Estilo.DESTAQUE)
		_mapa.draw_arc(o, 15, 0, TAU, 40, Color.WHITE, 2.5, true)
