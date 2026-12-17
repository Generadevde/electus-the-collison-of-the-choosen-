class_name Percepcao
extends RefCounted
## O que um participante sabe dos outros: vê, ouve ou lembra. Vale igual para bots e para o minimapa do jogador.

const CAMPO_GRAUS := 220.0
const VOZ := 30.0        ## aliados a esta distância avisam o que veem
const PERTO := 3.0        ## a esta distância percebe mesmo pelas costas

var corpo: Combatente
var resolver: CombatResolver
var alcance := 45.0
var memoria := 4.0
var conhecidos := {}      ## uid -> {quem, pos, quando, visto, ouvido}


func _init(c: Combatente, r: CombatResolver, memoria_s: float) -> void:
	corpo = c
	resolver = r
	memoria = memoria_s


## Quanto barulho alguém faz agora, em metros.
static func ruido(c: Combatente) -> float:
	if c.estado.em_golpe() or c.estado.fase == EstadoCombate.Fase.CONJURA:
		return 22.0
	if Regras.horizontal(c.velocity).length() > 3.0:
		return 8.0
	return 5.0 if c.estado.fase == EstadoCombate.Fase.USO else 0.0


func atualizar() -> void:
	var agora := resolver.tempo
	var longe := alcance * (resolver.clima.visao() if resolver.clima else 1.0) * (corpo.estado.cego_fator if corpo.estado.cego_s > 0.0 else 1.0)
	for c in resolver.participantes:
		if c == corpo:
			continue
		if not c.estado.vivo():
			conhecidos.erase(c.estado.uid)
			continue
		var d := Regras.distancia_h(corpo.global_position, c.global_position)
		var ve := false
		if d <= longe and (d <= PERTO or Regras.angulo_para(corpo.global_position, corpo.frente, c.global_position) <= CAMPO_GRAUS / 2.0):
			ve = CombatResolver.tem_visao(corpo, c)
		var ouve := not ve and (d <= ruido(c) or c.estado.revelado_s > 0.0 and corpo.estado.pode_atingir(c.estado))
		var k: Dictionary = conhecidos.get(c.estado.uid, {})
		if ve or ouve:
			conhecidos[c.estado.uid] = {"quem": c, "pos": c.global_position, "quando": agora, "visto": ve}
		elif not k.is_empty():
			k.visto = false
			if agora - k.quando > memoria:
				conhecidos.erase(c.estado.uid)
	if corpo.estado.equipe < 0:
		return
	for a in resolver.participantes:
		if a == corpo or a.percepcao == null or a.estado.equipe != corpo.estado.equipe or not a.estado.vivo():
			continue
		if Regras.distancia_h(corpo.global_position, a.global_position) > VOZ:
			continue
		for k in a.percepcao.conhecidos.values():
			var uid: int = k.quem.estado.uid
			if k.visto and k.quem.estado.vivo() and corpo.estado.pode_atingir(k.quem.estado) and (not conhecidos.has(uid) or conhecidos[uid].quando < k.quando):
				conhecidos[uid] = {"quem": k.quem, "pos": k.pos, "quando": k.quando, "visto": false}


## Levar dano revela de onde veio.
func avisar(c: Combatente) -> void:
	if c and c != corpo and c.estado.vivo():
		conhecidos[c.estado.uid] = {"quem": c, "pos": c.global_position, "quando": resolver.tempo, "visto": false}


func inimigos() -> Array:
	return conhecidos.values().filter(func(k): return corpo.estado.pode_atingir(k.quem.estado))
