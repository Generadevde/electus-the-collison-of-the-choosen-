class_name Intencao
extends RefCounted
## O que um participante quer fazer neste passo. PlayerInput e BotBrain emitem o mesmo tipo.

var mover := Vector3.ZERO      ## direção no plano XZ, comprimento até 1
var olhar := Vector3.FORWARD   ## direção desejada do corpo, no plano XZ
var atacar := false            ## apertou atacar neste passo
var guardar := false           ## mantém a guarda
var esquivar := false          ## apertou esquivar neste passo
var trocar := -1               ## índice da arma pedida (0 ou 1), -1 = nada
var mira := Vector3.ZERO       ## ponto no mundo para onde o projétil vai (ZERO = em frente)
var apanhar := false           ## apanhar o item mais próximo neste passo
var descartar := false         ## largar a arma ativa
var usar := -1                 ## utilitário a usar (0 ou 1)

var conjurar := -1             ## magia pedida (0, 1 ou 2)
var segurar := false           ## mantém apertado o botão da magia

var atacando := false          ## mantém o botão de atacar: armas automáticas seguem atirando
var trocar_modo := false       ## muda o modo de uso da arma
var recarregar := false
var ativa := -1                ## habilidade lendária: 0 da arma, 1 do que está vestido

var pular := false             ## apertou pular neste passo
var correr := false            ## mantém a corrida
var agachar := false           ## mantém agachado


func limpar_gatilhos() -> void:
	atacar = false
	esquivar = false
	pular = false
	trocar = -1
	apanhar = false
	descartar = false
	usar = -1
	trocar_modo = false
	recarregar = false
	ativa = -1
	conjurar = -1
