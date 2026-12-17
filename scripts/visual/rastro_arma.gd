class_name RastroArma
extends MeshInstance3D
## Fita que segue a lâmina durante a janela ativa e se desfaz logo depois.

const VIDA := 0.16
const SUB := 5  ## pontos intermediários, para a fita sair curva
var _pontos: Array = []  ## [base, ponta, idade]
var _im := ImmediateMesh.new()
var cor := Color(1.0, 0.5, 0.18)


func _ready() -> void:
	top_level = true
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	material_override = m


func atualizar(base: Vector3, ponta: Vector3, emitindo: bool, delta: float) -> void:
	if not emitindo and _pontos.is_empty():
		return
	for q in _pontos:
		q[2] += delta
	_pontos = _pontos.filter(func(q): return q[2] < VIDA)
	if emitindo:
		_pontos.append([base, ponta, 0.0])
	_im.clear_surfaces()
	if _pontos.size() < 2:
		return
	global_transform = Transform3D.IDENTITY
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _pontos.size()
	for i in n - 1:
		for s in SUB:
			var u := float(s) / SUB
			var pa: Array = _pontos[maxi(i - 1, 0)]
			var p0: Array = _pontos[i]
			var p1: Array = _pontos[i + 1]
			var pb: Array = _pontos[mini(i + 2, n - 1)]
			var a: float = 1.0 - lerpf(p0[2], p1[2], u) / VIDA
			_im.surface_set_color(Color(cor.r, cor.g, cor.b, 0.0))
			_im.surface_add_vertex(p0[0].cubic_interpolate(p1[0], pa[0], pb[0], u))
			_im.surface_set_color(Color(cor.lerp(Color.WHITE, 0.45), a * a * 0.7))
			_im.surface_add_vertex(p0[1].cubic_interpolate(p1[1], pa[1], pb[1], u))
	_im.surface_end()
