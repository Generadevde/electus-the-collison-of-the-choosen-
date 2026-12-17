class_name Hud
extends CanvasLayer
## HUD conforme 04_Gameplay_Magico: vida embaixo à esquerda, mira no centro, armas à direita.

var partida: MatchController
var _raiz: Control
var _vida: ProgressBar
var _vida_txt: Label
var _armas: Array = []
var _resultado: Control
var _res_titulo: Label
var _res_sub: Label
var _rodada: Label
var _dano: ColorRect
var _mira: Control


func montar(p: MatchController) -> void:
	partida = p
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.theme = Estilo.tema()
	add_child(_raiz)
	_dano = ColorRect.new()
	_dano.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/ui/vinheta.gdshader")
	_dano.material = mat
	_raiz.add_child(_dano)
	_montar_vida()
	_montar_armas()
	_mira = Mira.new()
	_mira.set_anchors_preset(Control.PRESET_CENTER)
	_raiz.add_child(_mira)
	_rodada = Estilo.rotulo("", 20)
	var pr := Estilo.painel([_rodada])
	pr.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 22)
	pr.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_raiz.add_child(pr)
	_montar_resultado()
	partida.rodada_iniciada.connect(_ao_iniciar)
	partida.rodada_terminada.connect(_ao_terminar)


func _montar_vida() -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	linha.add_child(Estilo.rotulo("✚", 24))
	_vida = Estilo.barra(Color(0.18, 0.78, 0.47), Vector2(230, 22))
	linha.add_child(_vida)
	_vida_txt = Estilo.rotulo("100 / 100", 20)
	_vida_txt.custom_minimum_size.x = 100
	linha.add_child(_vida_txt)
	var p := Estilo.painel([linha])
	p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 22)
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_raiz.add_child(p)


func _montar_armas() -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	for i in 2:
		var q := PanelContainer.new()
		q.custom_minimum_size = Vector2(150, 74)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var num := Estilo.rotulo(str(i + 1), 16, Color(0.6, 0.66, 0.7))
		var nome := Estilo.rotulo("", 18)
		for r in [num, nome]:
			r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(r)
		q.add_child(v)
		linha.add_child(q)
		_armas.append({"quadro": q, "nome": nome})
	var p := Estilo.painel([linha])
	p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_raiz.add_child(p)


func _montar_resultado() -> void:
	var v := VBoxContainer.new()
	_res_titulo = Estilo.rotulo("", 64)
	_res_sub = Estilo.rotulo("", 24, Color(0.8, 0.84, 0.86))
	for r in [_res_titulo, _res_sub]:
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(r)
	_resultado = Estilo.painel([v])
	_resultado.custom_minimum_size = Vector2(560, 170)
	_resultado.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 150)
	_resultado.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_resultado.visible = false
	_raiz.add_child(_resultado)


func _ao_iniciar(n: int) -> void:
	_resultado.visible = false
	_rodada.text = "Rodada %d" % n
	if partida.jogador:
		partida.jogador.atingido.connect(func(_d, _g): _forca_dano = 1.0)


func _ao_terminar(v: Combatente) -> void:
	_resultado.visible = true
	if v == null:
		_res_titulo.text = "Empate"
	elif v == partida.jogador:
		_res_titulo.text = "Vitória"
	elif partida.jogador:
		_res_titulo.text = "Derrota"
	else:
		_res_titulo.text = v.estado.nome + " venceu"
	_res_titulo.modulate = Color(0.45, 0.95, 0.65) if v and v == partida.jogador else (Color(1, 0.85, 0.5) if v == null else Color(1.0, 0.5, 0.42))
	_res_sub.text = "Enter para jogar outra rodada"


var _forca_dano := 0.0


func _process(delta: float) -> void:
	_forca_dano = move_toward(_forca_dano, 0.0, delta * 2.5)
	(_dano.material as ShaderMaterial).set_shader_parameter("forca", _forca_dano)
	var c := partida.em_foco()
	_mira.visible = c != null and c == partida.jogador
	if c == null:
		return
	var e := c.estado
	_vida.max_value = e.vida_max
	_vida.value = lerpf(_vida.value, e.vida, 1.0 - exp(-14.0 * delta))
	_vida_txt.text = "%d / %d" % [e.vida, e.vida_max]
	for i in 2:
		var tem: bool = i < e.armas.size() and not e.armas[i].is_empty()
		_armas[i].nome.text = e.armas[i].name if tem else "—"
		_armas[i].quadro.add_theme_stylebox_override("panel", Estilo.quadro(i == e.espaco))


class Mira extends Control:
	func _draw() -> void:
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(d * 6, d * 15, Color(0, 0, 0, 0.55), 4.0)
			draw_line(d * 6, d * 15, Color(1, 1, 1, 0.9), 2.0)
