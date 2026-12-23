class_name LotePecas
extends RefCounted
## Junta peças repetidas do cenário em MultiMesh, por blocos, para desenhar barato.

const BLOCO := 40.0
static var _malhas := {}  ## caminho -> Array de [Mesh, Transform3D]
var tom := Color.WHITE    ## multiplica a cor das peças (vegetação de cada bioma)
static var excluir: Callable   ## se valer e disser true para a posição, a peça não entra (ex.: cenário fora do muro caindo no mar)
static var _tingidas := {}
var _itens := {}          ## [caminho, bloco] -> Array[Transform3D]
var _de := {}             ## [caminho, bloco] -> dono de cada transformação (-1: ninguém)
var donos := {}           ## dono -> [[MultiMesh, instância, Transform3D], ...], preenchido por construir()


static func malhas(caminho: String) -> Array:
	if not _malhas.has(caminho):
		var r := []
		var n: Node3D = (load(caminho) as PackedScene).instantiate()
		_coletar(n, Transform3D.IDENTITY, r)
		n.free()
		_malhas[caminho] = r
	return _malhas[caminho]


static func _coletar(n: Node, t: Transform3D, r: Array) -> void:
	if n is Node3D:
		t = t * n.transform
	# As portas do kit vêm com a folha fechada; aqui o vão fica livre.
	if n is MeshInstance3D and not String(n.name).ends_with("_door"):
		r.append([n.mesh, t])
	for f in n.get_children():
		_coletar(f, t, r)


func por(caminho: String, t: Transform3D, dono := -1) -> void:
	var chave := [caminho, Vector2i(floori(t.origin.x / BLOCO), floori(t.origin.z / BLOCO))]
	if not _itens.has(chave):
		_itens[chave] = []
		_de[chave] = PackedInt32Array()
	_itens[chave].append(t)
	_de[chave].append(dono)


static func _tingir(m: Mesh, cor: Color) -> Mesh:
	var chave := [m, cor]
	if not _tingidas.has(chave):
		var n: Mesh = m.duplicate()
		for i in n.get_surface_count():
			var mat := n.surface_get_material(i)
			if mat is BaseMaterial3D:
				mat = mat.duplicate()
				mat.albedo_color *= cor
				n.surface_set_material(i, mat)
		_tingidas[chave] = n
	return _tingidas[chave]


## Atalho: posição, giro em graus no Y e escala.
func peca(caminho: String, pos: Vector3, giro := 0.0, escala := Vector3.ONE) -> void:
	if excluir.is_valid() and excluir.call(pos):
		return
	por(caminho, Transform3D(Basis(Vector3.UP, deg_to_rad(giro)).scaled_local(escala), pos))


func construir(pai: Node3D, sombra := true, ate := 0.0, material: Material = null) -> void:
	for chave in _itens:
		var ts: Array = _itens[chave]
		for par in malhas(chave[0]):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = par[0] if tom == Color.WHITE else _tingir(par[0], tom)
			mm.instance_count = ts.size()
			for i in ts.size():
				mm.set_instance_transform(i, ts[i] * par[1])
				if _de[chave][i] >= 0:
					if not donos.has(_de[chave][i]):
						donos[_de[chave][i]] = []
					donos[_de[chave][i]].append([mm, i, ts[i] * par[1]])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			if not sombra:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if ate > 0.0:
				mi.visibility_range_end = ate + BLOCO * 0.7
			if material:
				mi.material_override = material
			pai.add_child(mi)
	_itens.clear()
	_de.clear()
