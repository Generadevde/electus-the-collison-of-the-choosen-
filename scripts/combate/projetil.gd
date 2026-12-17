class_name Projetil
extends Node3D
## Projétil em voo. Quem o move e decide o acerto é o CombatResolver.

var dono: Combatente
var arma: Dictionary
var velocidade := Vector3.ZERO
var percorrido := 0.0
var quiques := 0
var furados: Array = []      ## uids que o tiro já atravessou
var origem := Vector3.ZERO


func montar(c: Combatente, a: Dictionary, de: Vector3, dir: Vector3) -> void:
	dono = c
	arma = a
	origem = de
	velocidade = dir * a.projectile.speed_mps
	position = de
	if DisplayServer.get_name() != "headless":
		add_child(Efeitos.corpo_projetil(a))


func _process(_d: float) -> void:
	if velocidade.length_squared() > 0.1 and is_inside_tree():
		look_at(global_position + velocidade, Vector3.UP if absf(velocidade.normalized().y) < 0.99 else Vector3.RIGHT)
