class_name PoseArma
extends SkeletonModifier3D
## Põe as mãos na arma depois da animação. Arma longa: coronha no ombro e mão esquerda sob o cano. Arma curta: braços
## estendidos e as duas mãos no punho. Cabo longo: a animação leva a arma e a mão esquerda agarra o cabo.
## Uma mão: lâmina erguida à frente quando parado; cajado em pé ao lado.
## `influence` mistura com a animação. Só visual: não muda mira nem acerto.

enum Tipo { NENHUM, LONGA, CURTA, HASTE, UMA, CAJADO }

var tipo := Tipo.NENHUM
var arma: Node3D                 ## filho do encaixe da mão direita
var apoio := Vector3.ZERO        ## onde a mão esquerda segura, nas medidas da arma
var pente := Vector3.ZERO
var inclina := 0.0               ## mira para cima ou para baixo, em radianos
var coice := 0.0                 ## 1 no tiro, cai para 0
var porte := 0.0                 ## cabo longo: 1 carrega com as duas mãos, 0 deixa a animação do golpe
var guarda := 0.0                ## 1 com a arma cruzada na frente do corpo
var saque := 0.0                 ## 1 ao trocar de arma: ela sobe da cintura
var recarga := -1.0              ## 0 a 1 enquanto recarrega
var so_olhos := false            ## segundo modificador, sempre com força total: só o gesto e a cabeça da primeira pessoa
var conjura := 0.0               ## 1 enquanto prepara ou solta uma magia
var olhar := 0.0                 ## para onde quem joga olha, para cima ou para baixo, em radianos
var sem_cabeca := false          ## primeira pessoa
var avanco := 0.0                ## estocada com a baioneta
var _b := {}
static var _dirs := {}
var _medida: Node3D
var _coronha := 0.0              ## quanto a arma passa para trás do punho


## Vira a arma de fogo para a frente da mão: cada esqueleto guarda o encaixe com um giro próprio.
static func alinhar(esq: Skeleton3D, n: Node3D) -> void:
	n.basis = _base(Vector3.UP, _dir_da_mao(esq, "r")).scaled(n.scale)


## Para onde os dedos apontam, visto do encaixe da mão.
static func _dir_da_mao(esq: Skeleton3D, l: String) -> Vector3:
	var k := [esq.get_instance_id(), l]
	if _dirs.has(k):
		return _dirs[k]
	if _dirs.size() > 400:
		_dirs.clear()
	var braco := esq.get_bone_global_rest(esq.find_bone("lowerarm." + l))
	var mao := esq.get_bone_global_rest(esq.find_bone("hand." + l))
	var enc := esq.get_bone_global_rest(esq.find_bone("handslot." + l))
	_dirs[k] = enc.basis.inverse() * (mao.origin - braco.origin).normalized()
	return _dirs[k]


## Base com Y em `cima` e Z o mais perto possível de `frente`.
static func _base(cima: Vector3, frente: Vector3) -> Basis:
	var y := cima.normalized()
	var x := y.cross(frente).normalized()
	return Basis(x, y, x.cross(y))


func _osso(nome: String) -> int:
	if not _b.has(nome):
		_b[nome] = get_skeleton().find_bone(nome)
	return _b[nome]


func _process_modification_with_delta(delta: float) -> void:
	if not so_olhos:
		_por_as_maos(delta)
		return
	if sem_cabeca and conjura > 0.01:
		_gesto()
	if sem_cabeca:   # primeira pessoa: a câmera fica no lugar da cabeça, então ela (com elmo e cabelo) encolhe até sumir
		var q := get_skeleton()
		if _osso("head") >= 0:
			q.set_bone_pose_scale(_osso("head"), Vector3.ONE * 0.001)


## Primeira pessoa: a mão esquerda sobe aberta à frente do rosto enquanto a magia é preparada e lançada.
func _gesto() -> void:
	var q := get_skeleton()
	if _osso("handslot.l") < 0 or _osso("head") < 0 or _osso("upperarm.l") < 0:
		return
	var cab := q.get_bone_global_pose(_osso("head")).origin
	var mira := Basis(Vector3.RIGHT, -olhar)
	var agora := q.get_bone_global_pose(_osso("handslot.l"))
	var alvo := Transform3D(_punho(q, "l", mira * Vector3(-0.7, 0.6, 0.2), mira * Vector3(0.15, 0.7, 0.7)), cab + mira * Vector3(0.2, -0.06, 0.42 + 0.12 * conjura))
	_braco(q, "l", agora.orthonormalized().interpolate_with(alvo.orthonormalized(), conjura), Vector3(0.7, -1.0, -0.3))


func _por_as_maos(_delta: float) -> void:
	if tipo == Tipo.NENHUM or not is_instance_valid(arma):
		return
	var q := get_skeleton()
	if _osso("handslot.l") < 0 or _osso("handslot.r") < 0:
		return
	if tipo == Tipo.HASTE:
		if porte > 0.0:
			var agora := q.get_bone_global_pose(_osso("handslot.r"))
			var peito := q.get_bone_global_pose(_osso("chest")).origin
			var alvo := _cruzar(q, Transform3D(_punho(q, "r", Vector3(0.8, 0.6, 0.35), Vector3(0.3, -0.3, 1.0)), peito + Vector3(-0.3, -0.5, 0.3)))
			alvo = agora.orthonormalized().interpolate_with(alvo.orthonormalized(), porte)
			_braco(q, "r", alvo, Vector3(-0.7, -0.8, -0.5))
		_segurar_haste(q)
		return
	if tipo in [Tipo.UMA, Tipo.CAJADO]:
		var mao := q.get_bone_global_pose(_osso("handslot.r")).origin
		var em_pe := tipo == Tipo.CAJADO
		mao += (Vector3(0.0, 0.16, 0.12) if em_pe else Vector3(0.08, 0.14, 0.12)) * (1.0 - saque) + Vector3(0.0, -0.1, -0.12) * saque
		var eixo := Vector3(-0.05, 1.0, 0.12) if em_pe else Vector3(0.22, 0.85, 0.6)
		_braco(q, "r", _cruzar(q, Transform3D(_punho(q, "r", eixo, Vector3(0.2, -0.15, 1.0)), mao)), Vector3(-0.6, -1.0, -0.4))
		if guarda > 0.5 and not em_pe:  # a palma esquerda apoia a lâmina
			_segurar_haste(q, 0.3, 0.55)
		return
	var longa := tipo == Tipo.LONGA
	if _medida != arma:
		_medida = arma
		_coronha = _medir_coronha(arma)
	# Tronco de lado para a arma longa, cabeça no alvo.
	var cab := q.get_bone_global_pose(_osso("head"))
	_girar(q, "chest", Basis(Vector3.UP, deg_to_rad(-28.0 if longa else -6.0)) * _endireitar(q, "chest"))
	var novo := q.get_bone_global_pose(_osso("head"))
	var tomba := Basis(Vector3.FORWARD, deg_to_rad(-9.0 if longa else 0.0)) * Basis(Vector3.RIGHT, -inclina * 0.6 + deg_to_rad(7.0 if longa else 0.0))
	q.set_bone_global_pose(_osso("head"), Transform3D(tomba * _endireitado(cab.basis, q.get_bone_global_rest(_osso("head")).basis), novo.origin))
	var ombro := q.get_bone_global_pose(_osso("upperarm.r")).origin
	var meio := (ombro + q.get_bone_global_pose(_osso("upperarm.l")).origin) * 0.5
	var baixa := sin(clampf(recarga, 0.0, 1.0) * PI) if recarga >= 0.0 else 0.0
	baixa = maxf(baixa, saque * saque * 1.6)
	var olho := inclina + coice * 0.09 - baixa * (0.35 if longa else -0.25)
	var mira := Basis(Vector3.RIGHT, -olho)
	var w := Transform3D.IDENTITY
	w.basis = Basis(Vector3.UP, baixa * 0.35) * mira * Basis(Vector3.BACK, baixa * -0.35)
	if longa:
		w.origin = ombro + Vector3(0.07, -0.02, 0.0) + mira * Vector3(0, 0, clampf(_coronha * arma.scale.x - 0.02, 0.26, 0.46) - coice * 0.05 + avanco * 0.3)
	else:
		w.origin = meio + Vector3(-0.06, 0.1 - baixa * 0.12, 0.0) + mira * Vector3(0, 0, 0.6 - coice * 0.07 - baixa * 0.16)
	_braco(q, "r", Transform3D(w.basis * arma.transform.basis.orthonormalized().inverse(), w.origin), Vector3(-0.75, -1.0, -0.1))
	# A arma foi junto com a mão; a esquerda vai até ela.
	var esc := arma.scale.x
	var alvo := apoio
	if recarga >= 0.0:
		alvo = apoio.lerp(pente + Vector3(0, -0.22 * sin(clampf(recarga * 2.0 - 0.35, 0.0, 1.0) * PI), 0), smoothstep(0.0, 0.18, recarga) * (1.0 - smoothstep(0.82, 1.0, recarga)))
	var polegar := Vector3(0.15, 0.35, 1.0) if longa else Vector3(0.1, 1.0, 0.1)
	var dedos := Vector3(-0.55, 0.75, 0.15) if longa else Vector3(-0.55, 0.0, 0.8)
	var alcance := _comprimento(q, "l") * 0.97
	var om := q.get_bone_global_pose(_osso("upperarm.l")).origin
	for k in 12:  # braço curto para a arma: a mão escorrega para trás até alcançar
		if (w * (alvo * esc)).distance_to(om) < alcance or not longa:
			break
		alvo.z -= 0.03
	_braco(q, "l", Transform3D(_punho(q, "l", w.basis * polegar, w.basis * dedos), w * (alvo * esc)), Vector3(0.45, -1.0, 0.0))


static func _medir_coronha(a: Node3D) -> float:
	var tras := 0.0
	for m in a.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var n: Node3D = m
		while n != a and n != null:
			t = n.transform * t
			n = n.get_parent() as Node3D
		tras = minf(tras, (t * m.mesh.get_aabb()).position.z)
	return -tras


## Tira a inclinação que a animação deu ao osso, mantendo a respiração pela posição.
func _endireitar(q: Skeleton3D, osso: String) -> Basis:
	return _endireitado(q.get_bone_global_pose(_osso(osso)).basis, q.get_bone_global_rest(_osso(osso)).basis)


static func _endireitado(agora: Basis, parado: Basis) -> Basis:
	return Basis(agora.get_rotation_quaternion().slerp(parado.get_rotation_quaternion(), 0.8))


func _girar(q: Skeleton3D, osso: String, b: Basis) -> void:
	q.set_bone_global_pose(_osso(osso), Transform3D(b, q.get_bone_global_pose(_osso(osso)).origin))


func _comprimento(q: Skeleton3D, l: String) -> float:
	var a := q.get_bone_global_rest(_osso("upperarm." + l)).origin
	var b := q.get_bone_global_rest(_osso("lowerarm." + l)).origin
	return a.distance_to(b) + b.distance_to(q.get_bone_global_rest(_osso("handslot." + l)).origin)


## Encaixe da mão com o polegar e os dedos nas direções pedidas.
func _punho(q: Skeleton3D, l: String, polegar: Vector3, dedos: Vector3) -> Basis:
	return _base(polegar, dedos) * _base(Vector3.UP, _dir_da_mao(q, l)).inverse()


## Leva o encaixe da mão até `alvo` dobrando ombro e cotovelo; o cotovelo aponta para `cotovelo`.
func _braco(q: Skeleton3D, l: String, alvo: Transform3D, cotovelo: Vector3) -> void:
	var enc := q.get_bone_pose(_osso("handslot." + l))
	var mao := alvo * enc.affine_inverse().orthonormalized()
	mao = Transform3D(alvo.basis * enc.basis.orthonormalized().inverse(), Vector3.ZERO)
	mao.origin = alvo.origin - mao.basis * enc.origin
	var pulso := q.get_bone_parent(_osso("hand." + l))
	var s := q.get_bone_global_pose(_osso("upperarm." + l)).origin
	var e := q.get_bone_global_pose(_osso("lowerarm." + l)).origin
	var h := q.get_bone_global_pose(_osso("hand." + l)).origin
	var l1 := s.distance_to(e)
	var l2 := e.distance_to(h)
	var v := mao.origin - s
	var dist := clampf(v.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.998)
	var d := v.normalized()
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var lado := (cotovelo - d * cotovelo.dot(d)).normalized()
	var ce := s + d * a + lado * sqrt(maxf(l1 * l1 - a * a, 0.0))
	_apontar(q, "upperarm." + l, e - s, ce - s)
	_apontar(q, "lowerarm." + l, q.get_bone_global_pose(_osso("hand." + l)).origin - ce, s + d * dist - ce)
	if pulso >= 0 and pulso != _osso("lowerarm." + l):
		q.set_bone_pose_rotation(pulso, q.get_bone_rest(pulso).basis.get_rotation_quaternion())
	q.set_bone_global_pose(_osso("hand." + l), Transform3D(mao.basis, q.get_bone_global_pose(_osso("hand." + l)).origin))


func _apontar(q: Skeleton3D, osso: String, de: Vector3, para: Vector3) -> void:
	var t := q.get_bone_global_pose(_osso(osso))
	var r := Quaternion(de.normalized(), para.normalized())
	q.set_bone_global_pose(_osso(osso), Transform3D(Basis(r) * t.basis, t.origin))


## Na guarda, a arma sobe atravessada na frente do peito.
func _cruzar(q: Skeleton3D, t: Transform3D) -> Transform3D:
	if guarda <= 0.0:
		return t
	var peito := q.get_bone_global_pose(_osso("chest")).origin
	var g := Transform3D(_punho(q, "r", Vector3(0.9, 0.5, 0.05), Vector3(0.25, 0.1, 1.0)), peito + Vector3(-0.26, -0.12, 0.42))
	return t.orthonormalized().interpolate_with(g.orthonormalized(), guarda)


## Martelo e machado: a mão esquerda fecha no ponto do cabo mais perto dela.
func _segurar_haste(q: Skeleton3D, de := 0.2, ate := 0.62) -> void:
	var enc := q.get_bone_global_pose(_osso("handslot.r")) * arma.transform
	var eixo := enc.basis.y.normalized()
	var esq := q.get_bone_global_pose(_osso("handslot.l"))
	var t := (esq.origin - enc.origin).dot(eixo)
	var esc := arma.scale.x
	t = clampf(t, de * esc, ate * esc) if t > -0.05 or guarda > 0.5 else clampf(t, -0.34 * esc, -0.2 * esc)
	var p := enc.origin + eixo * t
	var om := q.get_bone_global_pose(_osso("upperarm.l")).origin
	if p.distance_to(om) > _comprimento(q, "l") * 0.99:
		return
	var polegar := eixo if esq.basis.y.dot(eixo) >= 0.0 else -eixo
	_braco(q, "l", Transform3D(_punho(q, "l", polegar, (p - om).normalized() + Vector3(-0.3, 0, 0.3)), p), Vector3(0.6, -1.0, -0.2))
