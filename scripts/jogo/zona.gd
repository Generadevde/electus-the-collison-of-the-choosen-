class_name Zona
extends Node3D
## Zona segura: espera, encolhe, causa dano fora. O dano entra no mesmo passo dos golpes.

var dados: Dictionary
var fase := 0
var encolhendo := false
var relogio := 0.0
var centro := Vector2.ZERO
var raio := 1.0
var centro_alvo := Vector2.ZERO
var raio_alvo := 1.0
var _centro_ini := Vector2.ZERO
var _raio_ini := 1.0
var _rng := RandomNumberGenerator.new()
var _acumulado := {}
var _parede: MeshInstance3D
var _mat: ShaderMaterial


func montar(z: Dictionary, tamanho: float, semente: int) -> void:
	dados = z
	_rng.seed = semente
	raio = tamanho * 0.72
	centro = Vector2.ZERO
	_sortear_alvo()
	if DisplayServer.get_name() != "headless":
		_parede = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 1.0
		c.height = 60.0
		c.radial_segments = 96
		c.cap_top = false
		c.cap_bottom = false
		_parede.mesh = c
		_parede.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://scripts/visual/zona.gdshader")
		_parede.material_override = _mat
		add_child(_parede)


func _sortear_alvo() -> void:
	raio_alvo = minf(dados.phases[fase].radius_m, raio)
	var folga := maxf(raio - raio_alvo, 0.0)
	if fase == 0:
		folga = minf(folga, 45.0)  # a primeira zona não vai para o canto do mapa
	centro_alvo = centro + Vector2.from_angle(_rng.randf() * TAU) * folga * sqrt(_rng.randf()) * 0.85


func terminou() -> bool:
	return fase >= dados.phases.size()


## Segundos até a próxima mudança (começar a encolher, ou parar).
func restante() -> float:
	if terminou():
		return 0.0
	var f: Dictionary = dados.phases[fase]
	return maxf((f.shrink_s if encolhendo else f.wait_s) - relogio, 0.0)


func dps() -> float:
	return dados.phases[mini(fase, dados.phases.size() - 1)].dps


func fora(p: Vector3, folga := 0.0) -> bool:
	return Vector2(p.x, p.z).distance_to(centro) > raio - folga


func fora_do_alvo(p: Vector3, folga := 0.0) -> bool:
	return Vector2(p.x, p.z).distance_to(centro_alvo) > maxf(raio_alvo - folga, 0.5)


func passo(delta: float, lista: Array[Combatente]) -> Array:
	relogio += delta
	if not terminou():
		var f: Dictionary = dados.phases[fase]
		if encolhendo:
			var u := clampf(relogio / f.shrink_s, 0.0, 1.0)
			raio = lerpf(_raio_ini, raio_alvo, u)
			centro = _centro_ini.lerp(centro_alvo, u)
			if u >= 1.0:
				encolhendo = false
				relogio = 0.0
				fase += 1
				if not terminou():
					_sortear_alvo()
		elif relogio >= f.wait_s:
			encolhendo = true
			relogio = 0.0
			_raio_ini = raio
			_centro_ini = centro
	var impactos := []
	for i in lista.size():
		var c := lista[i]
		if c.estado.vivo() and fora(c.global_position):
			_acumulado[i] = _acumulado.get(i, 0.0) + delta
			if _acumulado[i] >= 1.0:
				_acumulado[i] -= 1.0
				impactos.append({"atacante": -1, "alvo": i, "guardado": false, "arma": "zona", "dano": int(dps())})
	return impactos


func _process(_d: float) -> void:
	if _parede:
		_parede.position = Vector3(centro.x, 28.0, centro.y)
		_parede.scale = Vector3(maxf(raio, 0.05), 1, maxf(raio, 0.05))
		_mat.set_shader_parameter("raio", raio)
