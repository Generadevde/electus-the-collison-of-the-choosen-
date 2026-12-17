class_name RastroArma
extends Node3D
## Fita que segue a lâmina durante a janela ativa. O desenho é do pacote Edgeflux (addons/edgeflux_fx, MIT).

var cor := Color(1.0, 0.5, 0.18):
	set(v):
		cor = v
		if _fita:
			_fita.palette = Efeitos.paleta_lamina(v)
var _fita: EdgefluxWeaponTrail3D
var _apagando := 0.0


func _ready() -> void:
	top_level = true
	if Efeitos.sem_tela():
		return
	_fita = EdgefluxWeaponTrail3D.new()
	_fita.lifetime = 0.2
	_fita.coverage = 0.9
	_fita.light_enabled = false
	_fita.emitting = false
	_fita.palette = Efeitos.paleta_lamina(cor)
	add_child(_fita)
	_fita.set_process(false)


func atualizar(base: Vector3, ponta: Vector3, emitindo: bool, delta: float) -> void:
	if _fita == null or (not emitindo and _apagando <= 0.0):
		return
	if emitindo and _apagando <= 0.0:
		_fita.clear()
		_fita.set_process(true)
	_apagando = 0.5 if emitindo else _apagando - delta
	global_transform = Transform3D.IDENTITY
	if emitindo:
		_fita.base_offset = base
		_fita.tip_offset = ponta
	_fita.emitting = emitindo
	if _apagando <= 0.0:
		_fita.clear()
		_fita.set_process(false)
