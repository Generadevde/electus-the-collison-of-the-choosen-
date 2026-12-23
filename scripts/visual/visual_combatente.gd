class_name VisualCombatente
extends Node3D
## Personagem animado. Só lê o EstadoCombate; nunca decide acerto.
## Camadas: locomoção → guarda (tronco) → ação (golpe, esquiva, reação).
## Cada trecho do golpe é esticado para durar exatamente o tempo do catálogo.

const OSSOS_TRONCO := ["spine", "chest", "head", "upperarm.l", "lowerarm.l", "wrist.l", "hand.l", "handslot.l",
	"upperarm.r", "lowerarm.r", "wrist.r", "hand.r", "handslot.r", "elbowIK.l", "handIK.l", "elbowIK.r", "handIK.r"]
const EM_LACO := ["Idle", "Running_A", "Walking_A", "Walking_Backwards", "Running_Strafe_Left", "Running_Strafe_Right",
	"Blocking", "2H_Melee_Idle", "Cheer", "Spellcasting", "2H_Ranged_Aiming", "1H_Ranged_Aiming"]

var corpo: Combatente
var _modelo: Node3D
var _tocador: AnimationPlayer
var _arvore: AnimationTree
var _raiz: AnimationNodeBlendTree
var _acao_anim: AnimationNodeAnimation
var _repouso: AnimationNodeAnimation
var _mao_d: Node3D
var _mao_e: Node3D
var _arma: Node3D
var _arma_id := ""
var _arma_modo := 0
var _pose: PoseArma         ## mãos na arma, por cima da animação
var _agachada: PoseAgachada
var _pulos := 0
var _no_ar := 0.0
var _no_ar_anim := false
var _solta := 0.0           ## segundos com as mãos ocupadas em outra coisa
var _disparos_vistos := 0
var _tiro_soou := false
var _recarregando := false
var _info_arma := {}
var _ponta: Marker3D
var _base: Marker3D
var _malhas: Array[MeshInstance3D] = []
const ANIM_CHEIA_M2 := 900.0     ## até 30 m da câmera, animação a cada quadro
const ANIM_MEIA_M2 := 2500.0     ## até 50 m, a cada 2; além, a cada 3
var _anim_acum := 0.0
var _anim_vez := randi() % 6       ## espalha os quadros de animação entre os personagens
const DESENHO_MAX_M := 140.0
var _brilho: StandardMaterial3D
var _brilho_arma: StandardMaterial3D
var _setor: MeshInstance3D
var _mat_setor: ShaderMaterial
var _arco_guarda: MeshInstance3D
var _mat_guarda: ShaderMaterial
var _rastro: RastroArma
var _fase_ant := -1
var _golpe_n := 0
var _golpe := ""
var _guarda := 0.0
var _loco := Vector2.ZERO
var _piscar := 0.0
var _caindo := false
var _estados_som := {}
var _voz_s := 0.0            ## até poder soltar a voz de novo
var _queima_som := 0.0
var _escudo_ant := 0
var _na_agua := false
var _orbe_mao: Node3D
var _olhos: PoseArma           ## gesto de magia e cabeça escondida na primeira pessoa
var _sem_energia := 0
var _domo: MeshInstance3D
var _forca_domo := 0.0
var _carregava := false
var _quebras := 0
var _cor_domo := ""
var _aura: Node3D
var _cor_aura := ""
var _marcas_equipe: Array = []
var _feixe: MeshInstance3D
var _gelo := 0.0
var _no_corpo := {}         ## em chamas, congelado ou preso: peça de cada um
var _marca: MeshInstance3D  ## onde a área ou a parede vai cair
var _setor_golpe: ArrayMesh
var _aviso_id := ""
var _aviso_malha: ArrayMesh
var _barra: MeshInstance3D
var _mat_barra: ShaderMaterial
var _passo := 0.0
var _arco_atual := 0.0
var _visivel: VisibleOnScreenNotifier3D


func montar(c: Combatente) -> void:
	corpo = c
	var caminho := Aparencia.corpo(c.modelo)
	_modelo = (load(caminho) as PackedScene).instantiate()
	_modelo.scale = Vector3.ONE * Aparencia.ESCALA_PERSONAGEM * c.estado.escala
	_modelo.rotation.y = PI  # o modelo olha para +Z; o jogo usa -Z como frente
	add_child(_modelo)
	Aparencia.pintar(_modelo, c.cores)
	ForjaVisual.vestir(_modelo, c.estado.itens_traje)
	_tocador = _modelo.find_children("*", "AnimationPlayer", true, false)[0]
	var esqueleto: Skeleton3D = _modelo.find_children("*", "Skeleton3D", true, false)[0]
	for n in _modelo.find_children("*", "BoneAttachment3D", true, false):
		var osso: String = n.bone_name
		if osso.begins_with("handslot"):
			for m in n.get_children():
				m.visible = false
			if osso.ends_with("r"): _mao_d = n
			else: _mao_e = n
	_mao_d = _garantir_mao(esqueleto, _mao_d, "handslot.r")
	_mao_e = _garantir_mao(esqueleto, _mao_e, "handslot.l")
	for nome in EM_LACO:
		if _tocador.has_animation(nome):
			_tocador.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	_montar_arvore(esqueleto)
	_agachada = PoseAgachada.new()      # antes das mãos na arma: as mãos seguem o corpo abaixado
	esqueleto.add_child(_agachada)
	_pose = PoseArma.new()
	_pose.influence = 0.0
	esqueleto.add_child(_pose)
	_olhos = PoseArma.new()
	_olhos.so_olhos = true
	esqueleto.add_child(_olhos)
	for m in _modelo.find_children("*", "MeshInstance3D", true, false):
		if m.visible:
			_malhas.append(m)
			m.visibility_range_end = DESENHO_MAX_M      # de muito longe (e na névoa) não se desenha
	_brilho = _material_brilho()
	_brilho_arma = _material_brilho()
	_setor = MeshInstance3D.new()
	_setor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_setor.top_level = true
	_mat_setor = ShaderMaterial.new()
	_mat_setor.shader = preload("res://scripts/visual/setor.gdshader")
	_setor.material_override = _mat_setor
	_setor.visible = false
	add_child(_setor)
	_arco_guarda = MeshInstance3D.new()
	_arco_guarda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arco_guarda.mesh = malha_arco_vertical(0.95, c.estado.combate.guard_arc_deg, 1.7)
	_mat_guarda = ShaderMaterial.new()
	_mat_guarda.shader = preload("res://scripts/visual/guarda.gdshader")
	_arco_guarda.material_override = _mat_guarda
	_arco_guarda.position.y = 0.05
	_arco_guarda.visible = false
	add_child(_arco_guarda)
	_rastro = RastroArma.new()
	add_child(_rastro)
	_visivel = VisibleOnScreenNotifier3D.new()
	_visivel.aabb = AABB(Vector3(-1.5, 0, -1.5) * c.estado.escala, Vector3(3, 3, 3) * c.estado.escala)
	add_child(_visivel)
	_barra = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 0.2)
	_barra.mesh = q
	_barra.position.y = 2.25 * c.estado.escala
	_barra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat_barra = ShaderMaterial.new()
	_mat_barra.shader = preload("res://scripts/visual/barra_vida.gdshader")
	_barra.material_override = _mat_barra
	add_child(_barra)


func _garantir_mao(esq: Skeleton3D, atual: Node3D, osso: String) -> Node3D:
	if atual:
		return atual
	var b := BoneAttachment3D.new()
	esq.add_child(b)
	b.bone_name = osso
	return b


static func _material_brilho() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


## Congelado, a animação para. Longe da câmera (e não sendo o jogador), avança só a cada 2 quadros, ou 3 além de
## 50 m, com o tempo acumulado: o movimento é o mesmo, só menos amostrado (com 100 em cena, pesa bastante).
func _animar(congelado: bool, dist2: float, delta: float) -> void:
	var passo := 1 if corpo.controlador is PlayerInput or dist2 < ANIM_CHEIA_M2 else 2 if dist2 < ANIM_MEIA_M2 else 3
	var manual := congelado or passo > 1
	_arvore.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if manual else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	if congelado or passo == 1:
		_anim_acum = 0.0
		return
	_anim_acum += delta
	if (Engine.get_process_frames() + _anim_vez) % passo == 0:
		_arvore.advance(_anim_acum)
		_anim_acum = 0.0


func _montar_arvore(esq: Skeleton3D) -> void:
	var loco := AnimationNodeBlendSpace2D.new()
	loco.sync = true
	for p in [["Idle", Vector2.ZERO], ["Running_A", Vector2(0, 1)], ["Walking_Backwards", Vector2(0, -1)],
			["Running_Strafe_Left", Vector2(-1, 0)], ["Running_Strafe_Right", Vector2(1, 0)]]:
		var no := _no_anim(p[0])
		if p[0] == "Idle":
			_repouso = no
		loco.add_blend_point(no, p[1], -1, p[0])
	_raiz = AnimationNodeBlendTree.new()
	_raiz.add_node("loco", loco)
	_raiz.add_node("loco_escala", AnimationNodeTimeScale.new())      # corrida: as pernas mais rápidas
	_raiz.add_node("guarda_anim", _no_anim("Blocking"))
	var mistura := AnimationNodeBlend2.new()
	_raiz.add_node("guarda", mistura)
	_acao_anim = _no_anim("Hit_A")
	_raiz.add_node("acao_anim", _acao_anim)
	_raiz.add_node("acao_escala", AnimationNodeTimeScale.new())
	var tiro := AnimationNodeOneShot.new()
	tiro.fadein_time = 0.06
	tiro.fadeout_time = 0.14
	_raiz.add_node("acao", tiro)
	_raiz.connect_node("loco_escala", 0, "loco")
	_raiz.connect_node("guarda", 0, "loco_escala")
	_raiz.connect_node("guarda", 1, "guarda_anim")
	_raiz.connect_node("acao_escala", 0, "acao_anim")
	_raiz.connect_node("acao", 0, "guarda")
	_raiz.connect_node("acao", 1, "acao_escala")
	_raiz.connect_node("output", 0, "acao")
	var base := str(_tocador.get_node(_tocador.root_node).get_path_to(esq))
	mistura.filter_enabled = true
	for o in OSSOS_TRONCO:
		mistura.set_filter_path(NodePath("%s:%s" % [base, o]), true)
		tiro.set_filter_path(NodePath("%s:%s" % [base, o]), true)
	_arvore = AnimationTree.new()
	_arvore.tree_root = _raiz
	_modelo.add_child(_arvore)
	_arvore.anim_player = _arvore.get_path_to(_tocador)
	_arvore.active = true


func _no_anim(nome: String) -> AnimationNodeAnimation:
	var n := AnimationNodeAnimation.new()
	n.animation = nome
	return n


## Toca uma ação por cima da locomoção. `so_tronco` deixa as pernas seguirem andando.
func tocar(nome: String, escala := 1.0, so_tronco := false) -> void:
	if not _tocador.has_animation(nome) or not _arvore.active:
		return
	_acao_anim.animation = nome
	(_raiz.get_node("acao") as AnimationNodeOneShot).filter_enabled = so_tronco
	_arvore.set("parameters/acao_escala/scale", escala)
	_arvore.set("parameters/acao/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func parar_acao() -> void:
	_arvore.set("parameters/acao/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func trocar_traje(itens: Array) -> void:
	ForjaVisual.vestir(_modelo, itens)


func _som_tiro(arma: Dictionary) -> String:
	return "fm_feixe" if _info_arma.has("feixe") else Sons.de_tiro(arma)


func _de_fogo() -> bool:
	return _pose.tipo in [PoseArma.Tipo.LONGA, PoseArma.Tipo.CURTA]


## Acompanha mira, coice, recarga e estocada. As mãos largam a arma para esquivar, conjurar, usar item ou apanhar.
func _segurar_arma(e: EstadoCombate, delta: float) -> void:
	_solta = maxf(_solta - delta, 0.0)
	var firme := e.vivo() and _solta == 0.0 and e.canal_s <= 0.0 and e.fase in [EstadoCombate.Fase.LIVRE, EstadoCombate.Fase.GUARDA, EstadoCombate.Fase.PREPARO, EstadoCombate.Fase.ATIVA, EstadoCombate.Fase.RECUPERACAO] and not e.planando
	if _pose.tipo in [PoseArma.Tipo.UMA, PoseArma.Tipo.CAJADO]:
		firme = firme and e.fase in [EstadoCombate.Fase.LIVRE, EstadoCombate.Fase.GUARDA]
	_pose.porte = move_toward(_pose.porte, 1.0 if e.fase in [EstadoCombate.Fase.LIVRE, EstadoCombate.Fase.GUARDA] else 0.0, delta * 8.0)
	_pose.guarda = move_toward(_pose.guarda, 1.0 if e.fase == EstadoCombate.Fase.GUARDA else 0.0, delta * 9.0)
	var lancando: bool = e.fase == EstadoCombate.Fase.CONJURA or e.canal_s > 0.0
	_olhos.conjura = move_toward(_olhos.conjura, 1.0 if lancando else 0.0, delta * (9.0 if lancando else 4.0))
	if corpo.controlador is PlayerInput:
		_olhos.olhar = deg_to_rad(corpo.controlador.pitch)
	# Na primeira pessoa a magia se junta na palma da mão erguida.
	if lancando and _olhos.sem_cabeca and _orbe_mao == null and e.conjurando >= 0 and e.conjurando < e.magias.size():
		var cor := Color(e.magias[e.conjurando].color)
		_orbe_mao = MagiaVisual._bola(0.04, cor.lightened(0.15) * 1.15)
		_orbe_mao.add_child(Efeitos.luz_fixa(cor, 2.5, 0.7))
		_orbe_mao.add_child(MagiaVisual.emissor({"n": 14, "vida": 0.35, "cor": cor.lightened(0.2), "vel": 0.5, "abertura": 180.0, "tam": 0.035, "sobe": 0.6}))
		_mao_e.add_child(_orbe_mao)
		_orbe_mao.position = Vector3(0, 0.1, 0)
		_orbe_mao.scale = Vector3.ONE * 0.2
		_orbe_mao.create_tween().tween_property(_orbe_mao, "scale", Vector3.ONE, 0.25)
	elif _orbe_mao != null and (not lancando or not _olhos.sem_cabeca):
		_orbe_mao.queue_free()
		_orbe_mao = null
	_pose.influence = move_toward(_pose.influence, 1.0 if firme and _pose.tipo != PoseArma.Tipo.NENHUM else 0.0, delta * 8.0)
	var cam := get_viewport().get_camera_3d()  # longe da câmera, a animação crua basta
	_pose.active = _pose.influence > 0.0 and (cam == null or cam.global_position.distance_squared_to(corpo.global_position) < 2500.0)
	if not _de_fogo():
		return
	var alvo := corpo.intencao.mira - corpo.torso() if corpo.intencao.mira != Vector3.ZERO else corpo.frente
	_pose.inclina = lerp_angle(_pose.inclina, clampf(atan2(alvo.y, Vector2(alvo.x, alvo.z).length()), -0.9, 0.9), 1.0 - exp(-14.0 * delta))
	_pose.coice = maxf(_pose.coice - delta * 7.0, 0.0)
	if e.disparos != _disparos_vistos:
		_disparos_vistos = e.disparos
		_pose.coice = 1.0
		if _tiro_soou:  # o primeiro tiro soa na janela ativa; os da rajada, aqui
			Sons.tocar(corpo, _som_tiro(e.armas[e.espaco]))
		_tiro_soou = true
	if e.fase != EstadoCombate.Fase.ATIVA:
		_tiro_soou = false
	var tempo: float = e.recarga_arma[e.espaco]
	if (tempo > 0.0) != _recarregando:
		_recarregando = tempo > 0.0
		var futuro: bool = e.armas[e.espaco].get("build", {}).get("theme", "") == "futurista"
		var ferrolho: bool = Sons._forma(e.armas[e.espaco]) in ["ferrolho", "escopeta"]
		if _recarregando and e.pente[e.espaco] <= 0 and not futuro:
			Sons.tocar(corpo, "vazio", -2.0)
		Sons.tocar(corpo, ("modo" if _recarregando else "celula") if futuro else "pente_sai" if _recarregando else "ferrolho" if ferrolho else "pente_entra")
	_pose.recarga = clampf(1.0 - tempo / e.armas[e.espaco].get("reload_s", 1.0), 0.0, 1.0) if tempo > 0.0 else -1.0
	var estoca := 0.0
	if not e.a_distancia() and not _info_arma.has("feixe"):
		estoca = -0.35 * e.progresso_fase() if e.fase == EstadoCombate.Fase.PREPARO else 1.0 if e.fase == EstadoCombate.Fase.ATIVA else 0.0
	_pose.avanco = move_toward(_pose.avanco, estoca, delta * 14.0)


func _trocar_arma(arma: Dictionary) -> void:
	_arma_id = arma.get("id", "")
	if _arma:
		_arma.queue_free()
		_arma = null
	if arma.is_empty():
		return
	_info_arma = Aparencia.modelo_da_arma(arma)
	if _feixe:
		_feixe.queue_free()
		_feixe = null
	if _info_arma.has("feixe"):
		_feixe = Efeitos.feixe(Color(arma.get("color", "#40e0ff")))
		_feixe.visible = false
		add_child(_feixe)
	_arma = Aparencia.no_da_arma(arma)
	(_mao_e if _info_arma.get("mao", "d") == "e" else _mao_d).add_child(_arma)
	_arma.scale *= Aparencia.escala_da_arma(corpo.modelo, _info_arma)
	var pg := Aparencia.pegada(arma, _info_arma)
	for k in pg:
		_pose.set(k, pg[k])
	_pose.arma = _arma
	if _de_fogo():
		PoseArma.alinhar(_pose.get_skeleton(), _arma)
	_repouso.animation = "Idle" if _de_fogo() else _info_arma.repouso
	if _fase_ant >= 0:  # trocou de arma no meio da partida: ela sobe da cintura
		_pose.saque = 1.0
		Sons.tocar(corpo, Sons.de_saque(arma))
	_rastro.cor = Color(arma.color) if arma.has("color") else Color(1.0, 0.5, 0.18)
	for m in _arma.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = _brilho_arma
	_ponta = Marker3D.new()
	_ponta.position.y = _info_arma.ponta
	_arma.add_child(_ponta)
	_base = Marker3D.new()
	_base.position.y = _info_arma.base
	_arma.add_child(_base)
	if arma.kind == "melee":
		_setor_golpe = malha_setor(arma.reach_m, arco_da_marca(arma))
	_mat_setor.set_shader_parameter("alcance", float(arma.reach_m))


func atualizar(delta: float) -> void:
	var e := corpo.estado
	var arma := e.arma_atual()
	if arma.get("id", "") != _arma_id:
		_trocar_arma(arma)
	if e.modo[e.espaco] != _arma_modo:  # outro modo: muda a marca do golpe no chão
		Sons.tocar(corpo, "modo")
		_arma_modo = e.modo[e.espaco]
		if arma.kind == "melee":
			_setor_golpe = malha_setor(arma.reach_m, arco_da_marca(arma))
		_mat_setor.set_shader_parameter("alcance", float(arma.reach_m))
	if e.fase != _fase_ant:
		_mudou_fase(_fase_ant, e, arma)
		_fase_ant = e.fase
	# Fora da tela ou muito longe, não gasta animação. O combate não depende disto.
	var cam := get_viewport().get_camera_3d()
	var dist2: float = 0.0 if cam == null else cam.global_position.distance_squared_to(corpo.global_position)
	var perto: bool = dist2 < 8100.0
	if e.vivo():
		_arvore.active = perto and (_visivel.is_on_screen() or corpo.controlador is PlayerInput)
		# Os ajustes de pose também param: sem eles o esqueleto não é recalculado a cada quadro (pesa com muitos bots).
		_pose.active = _arvore.active
		_agachada.active = _arvore.active
		_olhos.active = _arvore.active
		if not _arvore.active:
			_setor.visible = false
			_rastro.atualizar(Vector3.ZERO, Vector3.ZERO, false, delta)
			return
	_pose.saque = maxf(_pose.saque - delta * 4.5, 0.0)
	_segurar_arma(e, delta)
	# Locomoção pela velocidade real, no referencial do corpo.
	var local := corpo.global_transform.basis.inverse() * Regras.horizontal(corpo.velocity)
	var alvo := Vector2(local.x, -local.z) / maxf(e.velocidade, 0.1)
	_loco = _loco.lerp(alvo.limit_length(1.0), 1.0 - exp(-12.0 * delta))
	_arvore.set("parameters/loco/blend_position", _loco)
	var rapidez := Regras.horizontal(corpo.velocity).length() / maxf(e.velocidade, 0.1)
	_arvore.set("parameters/loco_escala/scale", clampf(rapidez, 1.0, 1.7) * (0.75 if e.agachado else 1.0))
	_agachada.peso = move_toward(_agachada.peso, 1.0 if e.agachado and e.vivo() else 0.0, delta * 7.0)
	_pulo_e_queda(e, delta)
	var guardando := e.fase == EstadoCombate.Fase.GUARDA
	_guarda = move_toward(_guarda, 1.0 if guardando else 0.0, delta * 9.0)
	_arvore.set("parameters/guarda/blend_amount", _guarda)
	_arco_guarda.visible = _guarda > 0.02
	_mat_guarda.set_shader_parameter("forca", _guarda)
	_barra.visible = e.vivo() and not e.firme and (e.vida < e.vida_max or e.protecao > 0) and perto and not corpo.controlador is PlayerInput
	_mat_barra.set_shader_parameter("vida", float(e.vida) / e.vida_max)
	_mat_barra.set_shader_parameter("protecao", float(e.protecao) / maxf(e.protecao_max, 1))
	if e.vivo() and corpo.is_on_floor():
		_passo += Regras.horizontal(corpo.velocity).length() * delta
		if _passo > 2.0 * e.escala:
			_passo = 0.0
			var chao := Sons.passo_em(corpo.global_position)
			if chao == "passo_agua" and not _na_agua:
				Sons.tocar(corpo, "agua_mergulho", -7.0)
			_na_agua = chao == "passo_agua"
			Sons.tocar(corpo, chao if not e.firme else "estrondo", -3.0 if not e.firme else -8.0, 1.0 / sqrt(e.escala))
			if not e.itens_traje.is_empty() and not e.firme:
				Sons.tocar(corpo, "passo_armadura", -6.0)
			if e.firme:
				Efeitos.poeira(corpo)
	if e.planando and not _caindo:
		tocar("Jump_Idle", 0.6)
		Sons.tocar(corpo, "planar", -4.0)
	_caindo = e.planando
	for m in _marcas_equipe:
		m.visible = e.vivo()
	if e.lento_s > 0.0 and e.vivo():
		_gelo += delta
		if _gelo > 0.15:
			_gelo = 0.0
			Efeitos.rajada(corpo, corpo.global_position + Vector3.UP * 0.4, {"n": 5, "cor": Color(0.55, 0.85, 1.0), "vel": 0.8, "grav": -0.6, "tam": 0.12, "vida": 0.6, "raio": 0.45})
	_mostrar_no_corpo("fogo", e.queima_s > 0.0 and e.vivo())
	_sons_de_estado(e, delta)
	_mostrar_no_corpo("gelo", e.congelado_s > 0.0 and e.paralisado_cor == "" and e.vivo())
	_mostrar_no_corpo("paralisia", e.congelado_s > 0.0 and e.paralisado_cor != "" and e.vivo())
	_animar(e.congelado_s > 0.0 and e.vivo(), dist2, delta)
	_mostrar_aura(e)
	_mostrar_no_corpo("natureza", e.preso_s > 0.0 and e.vivo())
	_mirar_no_chao(e)
	if e.canal_s > 0.0 and _golpe != "canal":
		_golpe = "canal"
		tocar("Spellcasting", 1.0, true)
	elif e.canal_s <= 0.0 and _golpe == "canal":
		_golpe = ""
		parar_acao()
	_forca_domo = move_toward(_forca_domo, 1.0 if e.escudo > 0 and e.vivo() else 0.0, delta * 5.0)
	if _forca_domo > 0.0 and (_domo == null or not _domo.visible and _cor_domo != e.escudo_cor):
		if _domo:
			_domo.queue_free()
		_cor_domo = e.escudo_cor
		_domo = Efeitos.domo() if _cor_domo == "" else Efeitos.domo(Color(_cor_domo))
		if not e.escudo_magia.is_empty():
			_domo.add_child(MagiaVisual.orbita(e.escudo_magia))
		add_child(_domo)
	if _domo:
		_domo.visible = _forca_domo > 0.0
		_domo.scale = Vector3.ONE * (0.6 + 0.4 * _forca_domo)
		_domo.material_override.set_shader_parameter("forca", _forca_domo)
	# Leitura do golpe: arma acende no preparo, marca no chão, rastro na janela ativa.
	var p := e.progresso_fase()
	var cor := Color(0, 0, 0, 0)
	# Golpe pesado: segurando o botão, o braço para no alto e a arma vai ficando branca; ao soltar, o golpe sai.
	var carregando := e.carregando()
	if carregando != _carregava:
		_carregava = carregando
		if _golpe != "" and not _de_fogo():
			_arvore.set("parameters/acao_escala/scale", 0.02 if carregando else 1.0)
		if carregando:
			Sons.tocar(corpo, "escudo_recarga", -8.0)
	if e.fase == EstadoCombate.Fase.ATIVA and e.pesado and antes_fase_pesado(e):
		Efeitos.luz(corpo, corpo.torso() + e.dir_golpe, Color(1.0, 0.9, 0.7), 5.0, 2.5, 0.15)
	if e.guardas_quebradas != _quebras:
		_quebras = e.guardas_quebradas
		Sons.tocar(corpo, "guarda_quebra")
		Efeitos.choque(self, corpo.torso(), 1.2)
		_voz("voz_esforco_forte", 0.5)
	match e.fase:
		EstadoCombate.Fase.PREPARO when carregando:
			var q: float = clampf((e.tempo_fase - e.arma_atual().windup_s) / maxf(e.combate.heavy_charge_s, 0.01), 0.0, 1.0)
			cor = Color(1.0, 0.5 + 0.5 * q, 0.1 + 0.9 * q, 0.7 + 0.3 * q)
			_marcar_chao(e, Color(1.0, 0.3 + 0.5 * q, 0.1 + 0.8 * q), 1.0)
		EstadoCombate.Fase.PREPARO:
			cor = Color(1.0, 0.5, 0.1, 0.15 + 0.55 * p)
			if not e.a_distancia():
				_marcar_chao(e, Color(1.0, 0.55, 0.12), p)
		EstadoCombate.Fase.ATIVA:
			cor = Color(1.0, 0.75, 0.5, 0.9)
			if not e.a_distancia():
				_marcar_chao(e, Color(1.0, 0.16, 0.06), 1.0)
		EstadoCombate.Fase.CONJURA when e.magias[e.conjurando].has("reserved") or e.magias[e.conjurando].operation == "cone" or e.magias[e.conjurando].has("recipe") and e.magias[e.conjurando].operation == "pulse":
			cor = Color(Color(e.magias[e.conjurando].color), 0.2 + 0.6 * p)
			_marcar_magia(e.magias[e.conjurando], p)
		_:
			_setor.visible = false
	_brilho_arma.albedo_color = cor
	if _feixe:
		_mostrar_feixe(e)
	if _arma and _ponta:
		_rastro.atualizar(_base.global_position, _ponta.global_position, e.fase == EstadoCombate.Fase.ATIVA and not e.a_distancia(), delta)
	if _piscar > 0.0:
		_piscar -= delta
		_brilho.albedo_color.a = clampf(_piscar / 0.16, 0.0, 1.0) * 0.8
		if _piscar <= 0.0:
			for m in _malhas:
				m.material_overlay = null


## Pulo: impulso, no ar e aterrissagem (só quando não há golpe tocando por cima).
func _pulo_e_queda(e: EstadoCombate, delta: float) -> void:
	var livre_anim := not e.em_golpe() and e.conjurando < 0 and _golpe == ""
	if e.pulos != _pulos:
		_pulos = e.pulos
		_no_ar_anim = false
		if livre_anim:
			tocar("Jump_Start", 1.5)
		Sons.tocar(corpo, "pulo", -6.0, 1.0 / sqrt(e.escala))
	var no_ar := e.vivo() and not e.planando and not corpo.is_on_floor()
	if no_ar:
		_no_ar += delta
		if _no_ar > 0.38 and not _no_ar_anim and livre_anim:
			_no_ar_anim = true
			tocar("Jump_Idle", 1.0)
	else:
		if _no_ar > 0.3 and e.vivo():
			if livre_anim:
				tocar("Jump_Land", 2.0)
			Sons.tocar(corpo, "queda", -8.0 if _no_ar < 0.8 else -3.0)
			if _no_ar > 0.8:
				Efeitos.poeira(corpo)
		_no_ar = 0.0
		_no_ar_anim = false


func _mudou_fase(antes: int, e: EstadoCombate, arma: Dictionary) -> void:
	if _golpe == "" and (e.fase == EstadoCombate.Fase.ATIVA or e.fase == EstadoCombate.Fase.RECUPERACAO):
		return
	match e.fase:
		EstadoCombate.Fase.PREPARO:
			var golpes: Array = _info_arma.golpes
			_golpe = golpes[_golpe_n % golpes.size()]
			_golpe_n += 1
			if not _de_fogo():  # arma de fogo: a PoseArma mostra o tiro
				tocar(_golpe, Aparencia.GOLPES[_golpe][0] / maxf(arma.windup_s, 0.01), corpo.velocity.length() > 0.6)
		EstadoCombate.Fase.ATIVA:
			var g: Array = Aparencia.GOLPES[_golpe]
			_arvore.set("parameters/acao_escala/scale", (g[1] - g[0]) / maxf(arma.active_s, 0.01))
			Sons.tocar(corpo, _som_tiro(arma) if e.a_distancia() or _info_arma.has("som") else Sons.de_balanco(arma))
			if e.a_distancia() and not arma.has("magia") and Sons._familia(arma) != "besta" and not Sons.de_tiro(arma).contains("silenciado"):
				var laser: bool = Sons.de_tiro(arma).begins_with("laser")   # clarão da boca do cano
				Efeitos.luz(corpo, corpo.torso() + corpo.frente * 1.1, Color(arma.get("color", "#66ccff")) if laser else Color(1.0, 0.78, 0.45), 5.0, 2.4, 0.09)
			if not e.a_distancia() and not _info_arma.has("som"):
				_voz("voz_esforco_forte" if arma.windup_s > 0.45 else "voz_esforco", 0.75 if arma.windup_s > 0.45 else 0.4)
		EstadoCombate.Fase.RECUPERACAO:
			var g: Array = Aparencia.GOLPES[_golpe]
			_arvore.set("parameters/acao_escala/scale", (g[2] - g[1]) / maxf(e.recuperacao(arma), 0.01))
		EstadoCombate.Fase.ESQUIVA:
			var d := corpo.global_transform.basis.inverse() * e.dir_esquiva
			var nome := "Dodge_Forward" if d.z < 0.0 else "Dodge_Backward"
			if absf(d.x) > absf(d.z):
				nome = "Dodge_Right" if d.x > 0.0 else "Dodge_Left"
			tocar(nome, 0.4 / e.combate.dodge_s)
			Efeitos.poeira(corpo)
			Sons.tocar(corpo, "esquiva")
			_voz("voz_folego", 0.6)
			if not e.itens_traje.is_empty():
				Sons.tocar(corpo, "passo_armadura", -3.0)
		EstadoCombate.Fase.MORTO:
			_setor.visible = false
			_arvore.active = false
			_tocador.play("Death_A", 0.1)
			Sons.tocar(corpo, "queda")
			_voz("voz_morte", 1.0, -2.0)
		EstadoCombate.Fase.USO:
			tocar("Use_Item", 1.6 / maxf(e.utils[e.util_em_uso].reg.use_s, 0.1), true)
			Sons.tocar(corpo, "usar")
		EstadoCombate.Fase.CONJURA:
			var m: Dictionary = e.magias[e.conjurando]
			tocar("Spellcast_Shoot" if m.operation in ["projectile", "cone", "beam"] else "Spellcast_Raise", (0.36 if m.operation in ["projectile", "cone"] else 0.5) / m.cast_s, corpo.velocity.length() > 0.6)
			if m.has("recipe"):
				MagiaVisual.nas_maos(corpo, _mao_d.global_position, m)
			else:
				Efeitos.rajada(corpo, _mao_d.global_position, {"n": 18, "cor": Color(m.color), "vel": 1.2, "grav": -1.0, "tam": 0.13, "vida": m.cast_s + 0.15, "raio": 0.18, "explosao": 0.3})
			Sons.tocar(corpo, "fm_preparo", -2.0, clampf(0.5 / maxf(m.cast_s, 0.1), 0.75, 1.5))
		EstadoCombate.Fase.GUARDA:
			var g := e.guarda()
			if g.arc_deg != _arco_atual:
				_arco_atual = g.arc_deg
				_arco_guarda.mesh = malha_arco_vertical(0.95, _arco_atual, 1.7)
			Sons.tocar(corpo, "guarda")
		_:
			if antes == EstadoCombate.Fase.USO:
				Efeitos.cura(corpo, e.ultimo_uso == "heal")
				Sons.tocar(corpo, "cura" if e.ultimo_uso == "heal" else "escudo_recarga")
			if antes >= 0 and antes != EstadoCombate.Fase.GUARDA and antes != EstadoCombate.Fase.CONJURA:
				parar_acao()


## O feixe sai do cano e vai até o alcance ou a primeira parede. Só desenho: quem acerta é o CombatResolver.
func _mostrar_feixe(e: EstadoCombate) -> void:
	_feixe.visible = e.fase == EstadoCombate.Fase.ATIVA
	if not _feixe.visible:
		return
	var de: Vector3 = _arma.global_transform * _info_arma.feixe
	var alcance: float = e.arma_atual().reach_m
	var ate := corpo.torso() + e.dir_golpe * alcance
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(corpo.torso(), ate, 1))
	if r:
		ate = r.position
	var y := (ate - de).normalized()
	var x := y.cross(Vector3.UP).normalized()
	_feixe.global_transform = Transform3D(Basis(x, y * de.distance_to(ate), x.cross(y)), (de + ate) / 2.0)


func apanhar() -> void:
	if corpo.estado.livre():
		_solta = 0.45
		tocar("PickUp", 2.6, true)
	var arma_nova: bool = corpo.estado.arma_atual().get("id", "") != _arma_id
	Sons.tocar(corpo, "apanhar_arma" if arma_nova else "apanhar")


## Câmera colada no corpo (parede atrás): some com o modelo em vez de mostrar por dentro.
func esconder_de_perto(distancia: float) -> void:
	_modelo.visible = distancia > 1.3
	_olhos.sem_cabeca = false


## Primeira pessoa: o corpo fica à vista (braços e arma), sem a cabeça.
func primeira_pessoa() -> void:
	_modelo.visible = true
	_olhos.sem_cabeca = true


## Onde ficam os olhos agora, seguindo a animação.
func olho() -> Vector3:
	var esq: Skeleton3D = _pose.get_skeleton()
	var i := esq.find_bone("head") if esq else -1
	if i < 0:
		return corpo.global_position + Vector3.UP * 1.62 * corpo.estado.escala
	return esq.global_transform * esq.get_bone_global_pose(i).origin + Vector3.UP * 0.09 * corpo.estado.escala


## Anel da cor da equipe nos pés e, nos aliados do jogador, uma seta que aparece através das paredes.
func marcar_equipe(cor: Color, aliado: bool) -> void:
	var anel := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.7
	q.orientation = PlaneMesh.FACE_Y
	anel.mesh = q
	anel.position.y = 0.06
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/visual/anel_equipe.gdshader")
	mat.set_shader_parameter("cor", cor)
	anel.material_override = mat
	add_child(anel)
	_marcas_equipe.append(anel)
	if aliado:
		var seta := Label3D.new()
		seta.text = "▼"
		seta.modulate = cor
		seta.font_size = 40
		seta.outline_size = 10
		seta.pixel_size = 0.0007
		seta.fixed_size = true
		seta.no_depth_test = true
		seta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		seta.position.y = 2.6
		add_child(seta)
		_marcas_equipe.append(seta)


func _mostrar_aura(e: EstadoCombate) -> void:
	var cor: String = e.bonus.get("cor", "") if e.vivo() else ""
	if cor == _cor_aura:
		return
	_cor_aura = cor
	if _aura:
		_aura.queue_free()
		_aura = null
	if cor != "":
		_aura = AjudanteVisual.aura(Color(cor))
		add_child(_aura)


## Voz do lutador (esforço, dor, queda), afinada num tom só dele. Não fala por cima de si mesmo.
func _voz(nome: String, chance := 1.0, volume_db := -4.0) -> void:
	if _voz_s > 0.0 and nome != "voz_morte" or randf() > chance:
		return
	var e := corpo.estado
	var tom := 0.62 if e.firme else 0.86 + 0.42 * (hash(e.nome) % 100) / 100.0
	Sons.tocar(corpo, nome, volume_db, tom / sqrt(e.escala))
	_voz_s = 0.55


## Sons do que está acontecendo com o corpo: gelo, paralisia, raízes, fogo, domo e passivas.
func _sons_de_estado(e: EstadoCombate, delta: float) -> void:
	if e.sem_energia != _sem_energia:
		_sem_energia = e.sem_energia
		if corpo.controlador is PlayerInput and _voz_s <= 0.3:
			Sons.interface("sem_energia", -5.0)
			_voz_s = maxf(_voz_s, 0.5)
	_voz_s = maxf(_voz_s - delta, 0.0)
	var agora := {"gelo": e.congelado_s > 0.0 and e.paralisado_cor == "", "paralisia": e.congelado_s > 0.0 and e.paralisado_cor != "", "raiz": e.preso_s > 0.0, "passiva": e.ligadas.has(true)}
	if not e.vivo():
		agora = {}
	for k in ["gelo", "paralisia", "raiz", "passiva"]:
		var sim: bool = agora.get(k, false)
		if sim != _estados_som.get(k, false) and _fase_ant >= 0:
			var nome: String = {"gelo": ["congelar", "descongelar"], "paralisia": ["paralisado", ""], "raiz": ["preso", ""], "passiva": ["fm_passiva_liga", "fm_passiva_desliga"]}[k][0 if sim else 1]
			if nome != "" and (sim or e.vivo()):
				Sons.tocar(corpo, nome)
		_estados_som[k] = sim
	if e.queima_s > 0.0 and e.vivo():
		_queima_som -= delta
		if _queima_som <= 0.0:
			_queima_som = 0.45
			Sons.tocar(corpo, "queimando")
	else:
		_queima_som = 0.0
	_escudo_ant = e.escudo


func _mostrar_no_corpo(qual: String, sim: bool) -> void:
	if sim and not _no_corpo.has(qual):
		_no_corpo[qual] = MagiaVisual.no_corpo(qual)
		add_child(_no_corpo[qual])
		_no_corpo[qual].scale = Vector3.ONE * corpo.estado.escala
	if _no_corpo.has(qual) and _no_corpo[qual].visible != sim:
		_no_corpo[qual].visible = sim


## Durante o preparo de uma área ou parede, todos veem onde ela vai cair.
func _mirar_no_chao(e: EstadoCombate) -> void:
	var m: Dictionary = e.magias[e.conjurando] if e.fase == EstadoCombate.Fase.CONJURA else {}
	if not m.get("operation", "") in ["zone", "wall", "rain", "trap", "turret", "totem"]:
		if _marca:
			_marca.queue_free()
			_marca = null
		return
	if _marca == null:
		_marca = MagiaVisual.marca(m)
		add_child(_marca)
	var p := CampoMagico.ponto_mirado(corpo, m[m.operation].get("place_m", m[m.operation].get("reach_m", 6.0)))
	var d := Regras.horizontal(p - corpo.global_position)
	_marca.global_position = p + Vector3.UP * 0.12
	_marca.global_rotation = Vector3(0, atan2(-d.x, -d.z), 0)


func conjurou(m: Dictionary) -> void:
	match m.operation:
		"pulse" when m.has("recipe"):
			MagiaVisual.onda(corpo, corpo.global_position, m.pulse.radius_m, m)
		"rain", "summon", "turret", "totem":
			MagiaVisual.som(corpo, corpo.torso(), m, "lancar", 0.0, {"rain": "fm_chuva", "summon": "fm_invocar", "turret": "fm_torreta", "totem": "fm_torre"}[m.operation])
		"cone", "zone", "wall", "dash", "beam", "trap":
			pass  # o CampoMagico desenha e soa
		"pulse":
			var fx := Efeitos.vfx(m, "area")
			Efeitos.pulso(corpo, fx.cor, m.pulse.radius_m, fx.tam, fx.dur)
			Sons.tocar(corpo, "fm_pulso" if not corpo.estado.firme else "estrondo")
		"shield":
			var fa := Efeitos.vfx(m, "aura")
			if _domo:
				_domo.queue_free()
			_domo = Efeitos.domo(fa.cor if fa.tem else Color(0.22, 0.48, 1.0).lerp(Color(m.color), 0.5), fa.tam)
			if m.has("recipe"):
				_domo.free()
				_cor_domo = m.color
				_domo = Efeitos.domo(Color(m.color), 1.0)
				_domo.add_child(MagiaVisual.orbita(m))
				Efeitos.area(corpo, corpo.global_position, Color(m.color), 1.6)
			add_child(_domo)
			MagiaVisual.som(corpo, corpo.torso(), m, "lancar", -4.0, "fm_escudo")
		_:
			MagiaVisual.som(corpo, corpo.torso(), m, "lancar", 0.0, "fm_projetil")


func pousar() -> void:
	tocar("Jump_Land", 1.2, true)
	Efeitos.poeira(corpo)
	Sons.tocar(corpo, "pouso")


func reviver() -> void:
	_tocador.stop()
	_arvore.active = true
	parar_acao()
	_fase_ant = -1


## Entrada de um adversário de onda: levanta do chão num clarão.
func surgir() -> void:
	tocar("Spawn_Ground" if not corpo.estado.firme else "Taunt", 1.6 if not corpo.estado.firme else 1.0)
	Efeitos.area(corpo, corpo.global_position, Color("#8a4bff") if not corpo.estado.firme else Color("#3fd9c2"), 1.2 * corpo.estado.escala)
	Sons.tocar(corpo, "estrondo" if corpo.estado.firme else "surgir")


func comemorar() -> void:
	if corpo.estado.vivo():
		tocar("Cheer")


## Aviso no chão de uma magia de adversário: círculo do pulso ou faixa na direção do tiro.
func _marcar_magia(m: Dictionary, p: float) -> void:
	if _aviso_id != m.id:
		_aviso_id = m.id
		_aviso_malha = malha_setor(m.pulse.radius_m, 360.0) if m.operation == "pulse" else malha_setor(m.cone.reach_m, m.cone.arc_deg) if m.operation == "cone" else malha_setor(m.projectile.reach_m * 0.6, 9.0)
	_setor.mesh = _aviso_malha
	_setor.visible = true
	_setor.global_position = corpo.global_position + Vector3.UP * 0.06
	_setor.global_rotation = Vector3(0, atan2(-corpo.frente.x, -corpo.frente.z), 0)
	_mat_setor.set_shader_parameter("alcance", m.pulse.radius_m if m.operation == "pulse" else m.cone.reach_m if m.operation == "cone" else m.projectile.reach_m * 0.6)
	_mat_setor.set_shader_parameter("cor", Color(1.0, 0.3, 0.1))
	_mat_setor.set_shader_parameter("progresso", p)


var _clarao_golpe := -1


## O clarão do golpe pesado sai uma vez por golpe.
func antes_fase_pesado(e: EstadoCombate) -> bool:
	if _clarao_golpe == e.golpes:
		return false
	_clarao_golpe = e.golpes
	return true


func _marcar_chao(e: EstadoCombate, c: Color, p: float) -> void:
	_setor.mesh = _setor_golpe
	_mat_setor.set_shader_parameter("alcance", float(e.arma_atual().reach_m))
	_setor.visible = true
	_setor.global_position = corpo.global_position + Vector3.UP * 0.05
	_setor.global_rotation = Vector3(0, atan2(-e.dir_golpe.x, -e.dir_golpe.z), 0)
	_mat_setor.set_shader_parameter("cor", c)
	_mat_setor.set_shader_parameter("progresso", p)


func reagir(dano: int, guardado: bool, arma := {}) -> void:
	_piscar = 0.16
	_brilho.albedo_color = Color(0.4, 0.7, 1.0) if guardado else Color(1.0, 0.45, 0.35)
	for m in _malhas:
		m.material_overlay = _brilho
	Efeitos.impacto(corpo, guardado, dano, arma)
	Efeitos.numero(corpo, dano, guardado)
	var e := corpo.estado
	if arma.has("recipe") or String(arma.get("id", "")).begins_with("spell."):
		Sons.tocar(corpo, "escudo_bate" if guardado or e.escudo > 0 else "impacto", -5.0)  # a magia já soa o próprio impacto
	elif guardado:
		Sons.tocar(corpo, Sons.de_bloqueio(e.arma_atual()), -1.0 if dano > 0 else -4.0)
	elif _escudo_ant > 0:
		Sons.tocar(corpo, "escudo_bate" if e.escudo > 0 else "escudo_quebra")
	else:
		Sons.tocar(corpo, Sons.de_acerto(arma), 2.0 if dano >= 35 else 0.0)
		if e.vivo():
			_voz("voz_dor_forte" if dano >= 30 else "voz_dor", 0.85 if dano >= 30 else 0.5)
		if e.protecao > 0 or not e.itens_traje.is_empty():
			Sons.tocar(corpo, "impacto_armadura", -7.0)
	if e.vivo() and not e.em_golpe() and e.fase != EstadoCombate.Fase.ESQUIVA:
		tocar("Block_Hit" if guardado else "Hit_A", 1.5, true)


## Setor plano no chão (alcance e arco), apontando para -Z.
## A marca no chão mostra o que o golpe pega: o leque inteiro na arma de área; uma faixa estreita na de alvo único.
static func arco_da_marca(arma: Dictionary) -> float:
	return float(arma.arc_deg) if Regras.em_area(arma) else minf(float(arma.arc_deg), 16.0)


static func malha_setor(raio: float, arco_graus: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(28, int(arco_graus / 5.0))
	var meio := deg_to_rad(arco_graus / 2.0)
	for i in n:
		var a0 := -meio + 2.0 * meio * i / n
		var a1 := -meio + 2.0 * meio * (i + 1) / n
		for v in [Vector3.ZERO, Vector3(-sin(a1), 0, -cos(a1)) * raio, Vector3(-sin(a0), 0, -cos(a0)) * raio]:
			st.add_vertex(v)
	return st.commit()


## Faixa curva vertical na frente do corpo (guarda), apontando para -Z. UV cobre a faixa.
static func malha_arco_vertical(raio: float, arco_graus: float, altura: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	var meio := deg_to_rad(arco_graus / 2.0)
	for i in n:
		for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var u := float(i + q[0]) / n
			var a := -meio + 2.0 * meio * u
			st.set_uv(Vector2(u, q[1]))
			st.add_vertex(Vector3(-sin(a) * raio, q[1] * altura, -cos(a) * raio))
	return st.commit()
