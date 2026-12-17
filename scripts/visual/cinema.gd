class_name Cinema
extends CanvasLayer
## Camada de acabamento de imagem entre o mundo e o HUD. Desligável em Configurações.

var _mat := ShaderMaterial.new()
var _dir_sol := Vector3.UP
var _forca := 0.0
var sol_visivel := 1.0   ## 0 com céu fechado ou à noite


func montar(sol: DirectionalLight3D) -> void:
	layer = -1
	_dir_sol = sol.basis.z
	_mat.shader = preload("res://scripts/visual/cinema.gdshader")
	var ret := ColorRect.new()
	ret.material = _mat
	ret.set_anchors_preset(Control.PRESET_FULL_RECT)
	ret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ret)


func _process(delta: float) -> void:
	visible = Preferencias.obter("cinema")
	var cam := get_viewport().get_camera_3d()
	if not visible or cam == null:
		return
	var frente := (-cam.global_basis.z).dot(_dir_sol)
	_forca = lerpf(_forca, smoothstep(0.1, 0.75, frente), 1.0 - exp(-8.0 * delta))
	_mat.set_shader_parameter("raios", _forca * sol_visivel)
	if frente > 0.02:
		_mat.set_shader_parameter("sol", cam.unproject_position(cam.global_position + _dir_sol * 100.0) / get_viewport().get_visible_rect().size)
