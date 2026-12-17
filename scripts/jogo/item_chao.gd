class_name ItemChao
extends Node3D
## Aparência de um item no chão: modelo girando devagar e um feixe de luz com a cor da categoria.

var _giro: Node3D


func montar(reg: Dictionary) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_giro = Node3D.new()
	_giro.position.y = 0.75
	add_child(_giro)
	var arma: bool = reg.id.begins_with("weapon.")
	var n: Node3D = Aparencia.no_da_arma(reg) if arma else (load(Aparencia.cena_do_item(reg)) as PackedScene).instantiate()
	n.scale = Vector3.ONE * (0.75 if arma else 0.7)
	if arma:
		n.rotation_degrees = Vector3(0, 0, 55)
		n.position = Vector3(0.3, -0.2, 0)
	else:
		n.position.y = -0.3
	_giro.add_child(n)
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		m.visibility_range_end = 55.0
	var feixe := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.03
	cil.bottom_radius = 0.09
	cil.height = 2.2
	cil.cap_top = false
	cil.cap_bottom = false
	cil.radial_segments = 12
	feixe.mesh = cil
	feixe.position.y = 1.1
	feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	feixe.visibility_range_end = 70.0
	feixe.material_override = Efeitos.material_feixe(Aparencia.cor_do_item(reg))
	add_child(feixe)


func _process(delta: float) -> void:
	if _giro:
		_giro.rotation.y += delta * 1.2
