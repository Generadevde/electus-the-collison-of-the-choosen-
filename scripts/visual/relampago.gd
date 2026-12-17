class_name Relampago
extends MeshInstance3D
## Feixes de raio que se redesenham várias vezes por segundo. `linhas`: pares [de, até] no mundo.

var linhas: Array = []
var sortear: Callable         ## opcional: devolve novas linhas a cada redesenho
var vida := 0.22
var largura := 0.07
var cor := Color(0.62, 0.55, 1.0)
var _t := 0.0
var _prox := 0.0
var _malha := ImmediateMesh.new()
static var _mat: StandardMaterial3D
static var _halo: StandardMaterial3D


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _malha
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat.vertex_color_use_as_albedo = true
		_mat.disable_fog = true
		_halo = _mat.duplicate()
		_halo.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_desenhar()


func _process(d: float) -> void:
	_t += d
	if _t >= vida:
		queue_free()
		return
	_prox -= d
	if _prox <= 0.0:
		_prox = 0.045
		_desenhar()


func _desenhar() -> void:
	_malha.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if sortear.is_valid():
		linhas = sortear.call()
	if linhas.is_empty():
		return
	var some := clampf((vida - _t) / 0.12, 0.0, 1.0)
	var olho := cam.global_position
	var fitas := []
	for l in linhas:
		var pts := _caminho(l[0], l[1], 0.14)
		fitas.append([pts, 1.0])
		# Um galho sai do meio de cada feixe comprido.
		if pts.size() > 5:
			var i := randi_range(1, pts.size() - 3)
			var ramo: Vector3 = (pts[i + 1] - pts[i]).normalized() * (l[1] - l[0]).length() * 0.3 + Vector3(randf_range(-1, 1), randf_range(-1, 0.4), randf_range(-1, 1)) * 0.6
			fitas.append([_caminho(pts[i], pts[i] + ramo, 0.2), 0.55])
	var forte := Color(cor.r * 0.75, cor.g * 0.6, cor.b, 1.0)
	_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _halo)
	for f in fitas:
		_fita(f[0], largura * 4.2 * f[1], Color(forte, 0.2 * some), olho)
		_fita(f[0], largura * 2.0 * f[1], Color(forte * 1.2, 0.75 * some), olho)
	_malha.surface_end()
	_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat)
	for f in fitas:
		_fita(f[0], largura * 0.7 * f[1], Color(cor.lerp(Color.WHITE, 0.6) * 1.5, some), olho)
	_malha.surface_end()


static func _caminho(a: Vector3, b: Vector3, torto: float) -> PackedVector3Array:
	var n := clampi(int(a.distance_to(b) / 0.5), 3, 14)
	var desvio := a.distance_to(b) / n * torto * 5.0
	var r := PackedVector3Array()
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		if i > 0 and i < n:
			p += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * desvio * 0.5
		r.append(p)
	return r


func _fita(p: PackedVector3Array, larg: float, c: Color, olho: Vector3) -> void:
	_malha.surface_set_color(c)
	for i in p.size() - 1:
		var lado := (p[i + 1] - p[i]).cross(olho - p[i]).normalized() * larg * 0.5
		for v in [p[i] - lado, p[i] + lado, p[i + 1] + lado, p[i] - lado, p[i + 1] + lado, p[i + 1] - lado]:
			_malha.surface_set_color(c)
			_malha.surface_add_vertex(v)
