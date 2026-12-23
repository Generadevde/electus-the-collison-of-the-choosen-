class_name PoseAgachada
extends SkeletonModifier3D
## Agachado por código (o modelo não tem essa animação): o quadril desce, cada pé fica onde a animação o pôs e o
## joelho dobra para a frente (duas peças, resolvido por triângulo). O tronco se inclina um pouco à frente.
## `peso` de 0 (em pé) a 1 (agachado). Só visual: a altura de acerto vem do Combatente.

var peso := 0.0
var descer := 0.55               ## metros que o quadril desce, nas medidas do esqueleto
var _b := {}


func _osso(nome: String) -> int:
	if not _b.has(nome):
		_b[nome] = get_skeleton().find_bone(nome)
	return _b[nome]


func _process_modification_with_delta(_delta: float) -> void:
	if peso <= 0.001:
		return
	var q := get_skeleton()
	if q == null or _osso("hips") < 0:
		return
	var quadril := q.get_bone_global_pose(_osso("hips"))
	var frente := (quadril.basis * Vector3(0, 0, 1)).normalized()      # o modelo olha para +Z
	var pes := {}
	for l in ["l", "r"]:
		pes[l] = q.get_bone_global_pose(_osso("foot." + l))
	# o quadril desce e vai um pouco para trás (o peso sobre os calcanhares)
	quadril.origin += Vector3.DOWN * descer * peso - frente * 0.08 * peso
	quadril.basis = Basis(quadril.basis.x, deg_to_rad(18.0) * peso) * quadril.basis
	q.set_bone_global_pose(_osso("hips"), quadril)
	var peito := q.get_bone_global_pose(_osso("spine"))
	q.set_bone_global_pose(_osso("spine"), Transform3D(Basis(quadril.basis.x, deg_to_rad(-6.0) * peso) * peito.basis, peito.origin))
	for l in ["l", "r"]:
		_perna(q, l, (pes[l] as Transform3D), frente)


## Coxa e canela de modo que o pé fique em `pe`, com o joelho para a frente.
func _perna(q: Skeleton3D, l: String, pe: Transform3D, frente: Vector3) -> void:
	var coxa_i := _osso("upperleg." + l)
	var canela_i := _osso("lowerleg." + l)
	var pe_i := _osso("foot." + l)
	var coxa := q.get_bone_global_pose(coxa_i)
	var canela := q.get_bone_global_pose(canela_i)
	var a := coxa.origin
	var l1 := a.distance_to(canela.origin)
	var l2 := canela.origin.distance_to(q.get_bone_global_pose(pe_i).origin)
	var alvo := pe.origin
	var d := clampf(a.distance_to(alvo), 0.05, l1 + l2 - 0.001)
	var eixo := (alvo - a).normalized()
	# ângulo na coxa pelo triângulo; o joelho vai para a frente do corpo
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var lado := eixo.cross(frente).normalized()
	if lado.length_squared() < 0.0001:
		lado = Vector3.RIGHT
	var joelho := a + eixo.rotated(lado, -acos(cos_a)) * l1
	if (joelho - a).dot(frente) < 0.0:
		joelho = a + eixo.rotated(lado, acos(cos_a)) * l1
	_apontar(q, coxa_i, coxa, joelho)
	var canela_nova := q.get_bone_global_pose(canela_i)
	_apontar(q, canela_i, canela_nova, alvo)
	# o pé volta ao giro que a animação deu
	var pe_agora := q.get_bone_global_pose(pe_i)
	q.set_bone_global_pose(pe_i, Transform3D(pe.basis, pe_agora.origin))


## Gira o osso (o Y dele vai ao filho) para apontar para `para`.
func _apontar(q: Skeleton3D, i: int, t: Transform3D, para: Vector3) -> void:
	var de := (t.basis * Vector3.UP).normalized()
	var quer := (para - t.origin).normalized()
	if de.cross(quer).length_squared() < 1e-8:
		return
	var giro := Quaternion(de, quer)
	q.set_bone_global_pose(i, Transform3D(Basis(giro) * t.basis, t.origin))
