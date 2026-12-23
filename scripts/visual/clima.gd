class_name Clima
extends Node3D
## Clima da arena: névoa, chuva, neve, nuvens, noite, vento e raios. Os valores vêm do catálogo (weathers),
## do mapa ou da escolha do jogador. A visibilidade vale igual para bots e jogador (ver Percepcao).

const CAMPOS := [["Névoa", "fog", 1.0], ["Chuva", "rain", 1.0], ["Neve", "snow", 1.0], ["Nuvens", "clouds", 1.0],
	["Luz", "light", 1.5], ["Noite", "night", 1.0], ["Vento", "wind", 1.0], ["Raios", "lightning", 1.0]]
const SOM := "res://assets/electus/audio/"
const LAMPADAS := 6

var atual := {}
var _alvo := {}
var _ciclo: Array = []       ## climas que se revezam no dinâmico
var _ciclo_s := 0.0
var _relogio := 0.0
var _i := 0
var _cat: Catalogo
var _comb: Dictionary
var _luz: DirectionalLight3D
var _env: Environment
var _ceu: ShaderMaterial
var _cinema: Cinema
var _paleta: Dictionary
var _chuva: GPUParticles3D
var _neve: GPUParticles3D
var _bruma: GPUParticles3D
var _sons := {}
var _luzes: Array[OmniLight3D] = []
var _fogos: Array = []       ## [posição, cor]
var _passo := 0.0
var _raio_em := 6.0
var _clarao := 0.0
var _coberto := false


## Valores completos de um clima: o preset do catálogo com os ajustes por cima. Pedido vazio = o do mapa.
static func resolver(cat: Catalogo, mapa: Dictionary, pedido := {}) -> Dictionary:
	var w: Dictionary = pedido if not pedido.is_empty() else mapa.get("weather", {})
	var r: Dictionary = cat.item(w.get("base", "")).duplicate(true)
	if r.is_empty():
		r = cat.lista("weathers")[0].duplicate(true)
	r.merge(w, true)
	return r


## Deslizadores para ajustar um clima {base, ...}. Servem ao menu, ao editor e à pausa.
static func controles(cat: Catalogo, w: Dictionary, mudou: Callable) -> Array:
	var v := resolver(cat, {}, w)
	var r := []
	for c in CAMPOS:
		r.append(Estilo.deslizador(c[0], 0.2 if c[1] == "light" else 0.0, c[2], 0.05, v[c[1]], func(x):
			w[c[1]] = snappedf(x, 0.01)
			mudou.call()))
	r.append(Estilo.deslizador("Hora", 0.0, 24.0, 0.25, v.get("hour", 14.0), func(x):
		w.hour = snappedf(x, 0.25)
		mudou.call(), "%.1f h"))
	return r


## Altura do sol (−1 a 1) na hora do dia: nasce às 6 h, a pino ao meio-dia, se põe às 18 h.
static func sol_da_hora(h: float) -> float:
	return sin((h - 6.0) / 12.0 * PI)


## Quanto de noite a hora traz (0 de dia, 1 depois do anoitecer).
static func noite_da_hora(h: float) -> float:
	return 1.0 - smoothstep(-0.25, 0.05, sol_da_hora(h))


## Luz dourada do nascer e do pôr do sol (0 a 1).
static func dourado_da_hora(h: float) -> float:
	var e := sol_da_hora(h)
	return smoothstep(-0.22, 0.0, e) * (1.0 - smoothstep(0.05, 0.4, e))


func montar(cat: Catalogo, valores: Dictionary, luz: DirectionalLight3D, env: Environment, ceu: ShaderMaterial, cinema: Cinema, tema: Tema) -> void:
	_cat = cat
	_comb = cat.dados.combat
	_luz = luz
	_env = env
	_ceu = ceu
	_cinema = cinema
	_paleta = tema.paleta
	if DisplayServer.get_name() != "headless":
		_criar_particulas()
		for s in ["chuva", "vento"]:
			var a := AudioStreamPlayer.new()
			a.bus = "Ambiente"
			a.stream = Trilha._laco(s)
			a.volume_db = -80.0
			add_child(a)
			a.play()
			_sons[s] = a
		var t := AudioStreamPlayer.new()
		t.bus = "Ambiente"
		t.stream = load(SOM + "trovao.ogg")
		add_child(t)
		_sons.trovao = t
	definir(valores, true)


## Troca o clima. Sem `ja`, passa aos poucos.
func definir(v: Dictionary, ja := false) -> void:
	_ciclo = v.get("cycle", [])
	_ciclo_s = v.get("cycle_s", 60.0)
	_relogio = 0.0
	_i = 0
	_alvo = _so_campos(v if _ciclo.is_empty() else _cat.item(_ciclo[0]))
	if ja or atual.is_empty():
		atual = _alvo.duplicate()
	_aplicar()


static func _so_campos(v: Dictionary) -> Dictionary:
	var r := {}
	for c in CAMPOS:
		r[c[1]] = float(v[c[1]])
	if v.has("hour"):
		r.hour = float(v.hour)
		r.night = maxf(r.night, noite_da_hora(r.hour))      # a noite da hora vale para a visão de todos
	return r


## Fração do alcance normal a que se enxerga alguém.
func visao() -> float:
	return clampf(1.0 - atual.fog * _comb.sight_loss_fog - maxf(atual.rain, atual.snow) * _comb.sight_loss_rain - atual.night * _comb.sight_loss_night, 0.25, 1.0)


func _physics_process(delta: float) -> void:
	if not _ciclo.is_empty():
		_relogio += delta
		if _relogio >= _ciclo_s:
			_relogio = 0.0
			_i = (_i + 1) % _ciclo.size()
			_alvo = _so_campos(_cat.item(_ciclo[_i]))
	_passo -= delta
	if _passo > 0.0:
		return
	_passo = 0.2
	if atual != _alvo:
		for k in _alvo:
			atual[k] = move_toward(atual.get(k, _alvo[k]), _alvo[k], 0.2 / 12.0 * (24.0 if k == "hour" else 1.0))
		if not _alvo.has("hour"):
			atual.erase("hour")
		_aplicar()


## Lugares que acendem à noite.
func por_fogos(lista: Array) -> void:
	_fogos = lista
	if DisplayServer.get_name() == "headless" or not _luzes.is_empty():
		return
	for i in LAMPADAS:
		var l := OmniLight3D.new()
		l.omni_range = 12.0
		l.omni_attenuation = 1.2
		l.visible = false
		add_child(l)
		_luzes.append(l)


func _aplicar() -> void:
	if _env == null or DisplayServer.get_name() == "headless":
		return
	var a := atual
	var cinza := Color(0.62, 0.66, 0.70)
	var noite := Color(0.035, 0.055, 0.12)
	var f := func(c: String, quanto: float) -> Color: return Color(_paleta[c]).lerp(cinza, a.clouds * quanto).lerp(noite, a.night * 0.9)
	_ceu.set_shader_parameter("topo", f.call("sky_top", 0.85))
	_ceu.set_shader_parameter("horizonte", f.call("sky_horizon", 0.8).lerp(Color(0.10, 0.14, 0.24), a.night * 0.5))
	_ceu.set_shader_parameter("nuvem", f.call("cloud", 0.45))
	_ceu.set_shader_parameter("cobertura", lerpf(0.42, 0.95, a.clouds))
	_ceu.set_shader_parameter("estrelas", a.night * (1.0 - a.clouds))
	_ceu.set_shader_parameter("disco", (1.0 - a.clouds) * (1.0 - a.night * 0.9))
	_luz.light_color = Color(_paleta.sun).lerp(Color(0.86, 0.90, 0.95), a.clouds * 0.8).lerp(Color(0.66, 0.76, 1.0), a.night)
	_luz.shadow_opacity = 1.0 - a.clouds * 0.55
	_env.ambient_light_color = Color(_paleta.ambient).lerp(Color(0.52, 0.58, 0.74), a.night)
	_env.fog_light_color = f.call("fog", 0.7).lerp(Color(0.10, 0.13, 0.22), a.night * 0.6)
	if a.has("hour"):
		# sol que anda: leste ao amanhecer, alto ao meio-dia, oeste ao entardecer; luz dourada nas pontas do dia
		var e: float = sol_da_hora(a.hour)
		var dourado: float = dourado_da_hora(a.hour) * (1.0 - a.clouds * 0.7)
		var quente := Color(1.0, 0.56, 0.30)
		_luz.rotation_degrees = Vector3(-maxf(rad_to_deg(asin(clampf(e, -1.0, 1.0))), 8.0), 90.0 - (a.hour - 6.0) / 12.0 * 180.0, 0.0)
		_luz.light_color = _luz.light_color.lerp(quente, dourado * 0.85)
		_ceu.set_shader_parameter("horizonte", (_ceu.get_shader_parameter("horizonte") as Color).lerp(Color(1.0, 0.52, 0.32), dourado * 0.8))
		_ceu.set_shader_parameter("topo", (_ceu.get_shader_parameter("topo") as Color).lerp(Color(0.36, 0.34, 0.58), dourado * 0.5))
		_env.ambient_light_color = _env.ambient_light_color.lerp(Color(0.85, 0.62, 0.55), dourado * 0.4)
		_env.fog_light_color = _env.fog_light_color.lerp(Color(0.95, 0.62, 0.48), dourado * 0.5)
		_ceu.set_shader_parameter("disco", (1.0 - a.clouds) * (1.0 - a.night * 0.9) * (1.0 + dourado))
	_env.fog_density = 0.0015 + pow(a.fog, 1.7) * 0.05 + maxf(a.rain, a.snow) * 0.004
	_env.fog_sky_affect = clampf(a.fog * 1.3, 0.0, 1.0)
	_iluminar()
	_cinema.sol_visivel = (1.0 - a.clouds) * (1.0 - a.night)
	RenderingServer.global_shader_parameter_set("molhado", a.rain)
	RenderingServer.global_shader_parameter_set("nevado", a.snow)
	RenderingServer.global_shader_parameter_set("vento", a.wind)
	_chuva.amount_ratio = maxf(a.rain, 0.01)
	_chuva.emitting = a.rain > 0.02
	(_chuva.process_material as ParticleProcessMaterial).direction = Vector3(a.wind * 0.35, -1, a.wind * 0.12)
	_neve.amount_ratio = maxf(a.snow, 0.01)
	_neve.emitting = a.snow > 0.02
	(_neve.process_material as ParticleProcessMaterial).direction = Vector3(a.wind * 1.6, -1, a.wind * 0.6)
	_bruma.emitting = a.fog > 0.12
	var cor: Color = _env.fog_light_color
	cor.a = 0.16 * a.fog
	((_bruma.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_color = cor
	_sons.chuva.volume_db = linear_to_db(maxf(a.rain * 0.8, 0.0001))
	_sons.vento.volume_db = linear_to_db(maxf(a.wind * 0.6, 0.0001))


func _iluminar() -> void:
	var a := atual
	_luz.light_energy = 1.35 * a.light * (1.0 - a.clouds * 0.5) * lerpf(1.0, 0.32, a.night) + _clarao * 2.2
	_env.ambient_light_energy = 0.55 * lerpf(1.0, a.light, 0.5) * lerpf(1.0, 0.72 + a.clouds * 0.35, a.night) + _clarao * 0.9


func _criar_particulas() -> void:
	_chuva = _emissor(1500, 0.75, 17.0, 9.0)
	var p: ParticleProcessMaterial = _chuva.process_material
	p.initial_velocity_min = 19.0
	p.initial_velocity_max = 24.0
	_chuva.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	_chuva.draw_pass_1 = _placa(Vector2(0.018, 0.65), Color(0.78, 0.86, 0.95, 0.34))
	var mc: StandardMaterial3D = (_chuva.draw_pass_1 as QuadMesh).material
	mc.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA  # some perto da câmera, onde viraria um risco grosso
	mc.distance_fade_min_distance = 1.5
	mc.distance_fade_max_distance = 5.0
	_neve = _emissor(1100, 6.0, 17.0, 7.0)
	p = _neve.process_material
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.2
	p.spread = 14.0
	_neve.draw_pass_1 = _placa(Vector2(0.09, 0.09), Color(1, 1, 1, 0.95), true)
	((_neve.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_texture = _redondo()
	_bruma = _emissor(26, 14.0, 34.0, 0.5)
	p = _bruma.process_material
	p.emission_ring_inner_radius = 9.0
	p.emission_ring_height = 2.5
	p.direction = Vector3(1, 0, 0.3)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.9
	p.scale_min = 0.8
	p.scale_max = 1.6
	var curva := Gradient.new()
	curva.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	curva.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var rampa := GradientTexture1D.new()
	rampa.gradient = curva
	p.color_ramp = rampa
	var q := _placa(Vector2(15, 6), Color.WHITE, true)
	var m: StandardMaterial3D = q.material
	m.albedo_texture = _redondo()
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 2.0
	_bruma.draw_pass_1 = q


static func _redondo() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	return tx


func _emissor(n: int, vida: float, raio: float, pre: float) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = n
	g.lifetime = vida
	g.preprocess = minf(pre, vida)
	g.emitting = false
	g.visibility_aabb = AABB(Vector3(-50, -30, -50), Vector3(100, 60, 100))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = raio
	p.emission_ring_inner_radius = 0.0
	p.emission_ring_height = 1.0
	p.gravity = Vector3.ZERO
	p.spread = 1.0
	g.process_material = p
	add_child(g)
	return g


static func _placa(tam: Vector2, cor: Color, de_frente := false) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = tam
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = cor
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	if de_frente:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
	q.material = m
	return q


func _process(delta: float) -> void:
	if _chuva == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := cam.global_position
	var frente := Regras.horizontal(-cam.global_basis.z).normalized()
	_chuva.global_position = p + frente * 6.0 + Vector3.UP * 9.0
	_neve.global_position = p + frente * 6.0 + Vector3.UP * 6.0
	_bruma.global_position = p + Vector3.DOWN * 1.0
	if Engine.get_process_frames() % 12 == 0:
		_ver_teto(p)
		_acender(p)
	_trovejar(delta)


## Debaixo de telhado, chove e neva só em volta.
func _ver_teto(p: Vector3) -> void:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.UP * 12.0, 1)
	var sob := not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	if sob != _coberto:
		_coberto = sob
		for g in [_chuva, _neve]:
			(g.process_material as ParticleProcessMaterial).emission_ring_inner_radius = 11.0 if sob else 0.0


func _acender(p: Vector3) -> void:
	if _luzes.is_empty():
		return
	var forca := clampf(atual.night * 1.2 + atual.clouds * 0.25 - 0.15, 0.0, 1.0)
	var perto := _fogos.filter(func(f): return f[0].distance_squared_to(p) < 3600.0) if forca > 0.02 else []
	perto.sort_custom(func(a, b): return a[0].distance_squared_to(p) < b[0].distance_squared_to(p))
	for i in LAMPADAS:
		_luzes[i].visible = i < perto.size()
		if i < perto.size():
			_luzes[i].global_position = perto[i][0]
			_luzes[i].light_color = perto[i][1]
			_luzes[i].light_energy = forca * 3.2 * randf_range(0.92, 1.0)


func _trovejar(delta: float) -> void:
	if _clarao > 0.0:
		_clarao = maxf(_clarao - delta * 3.5, 0.0)
		_iluminar()
	if atual.lightning < 0.02:
		return
	_raio_em -= delta
	if _raio_em > 0.0:
		return
	_raio_em = randf_range(7.0, 16.0) / maxf(atual.lightning, 0.2)
	_clarao = randf_range(0.6, 1.0)
	_iluminar()
	var t: AudioStreamPlayer = _sons.trovao
	t.volume_db = linear_to_db(0.35 + 0.45 * atual.lightning)
	t.pitch_scale = randf_range(0.85, 1.15)
	get_tree().create_timer(randf_range(0.5, 2.2), false).timeout.connect(t.play)
