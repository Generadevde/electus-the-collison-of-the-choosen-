class_name Intencao
extends RefCounted
## O que um participante quer fazer neste passo. PlayerInput e BotBrain emitem o mesmo tipo.

var mover := Vector3.ZERO      ## direção no plano XZ, comprimento até 1
var olhar := Vector3.FORWARD   ## direção desejada do corpo, no plano XZ
var atacar := false            ## apertou atacar neste passo
var guardar := false           ## mantém a guarda
var esquivar := false          ## apertou esquivar neste passo
var trocar := -1               ## índice da arma pedida (0 ou 1), -1 = nada


func limpar_gatilhos() -> void:
	atacar = false
	esquivar = false
	trocar = -1
