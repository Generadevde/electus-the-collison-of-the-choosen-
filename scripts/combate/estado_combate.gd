class_name EstadoCombate
extends RefCounted
## Estado de combate de um participante. Criado a partir do registro do ator; o registro não muda.

enum Fase { LIVRE, GUARDA, PREPARO, ATIVA, RECUPERACAO, ESQUIVA, MORTO }
const NOMES_FASE := ["livre", "guarda", "preparo", "ativa", "recuperação", "esquiva", "morto"]

static var _proximo_uid := 1

var uid: int
var equipe := -1                 ## -1 = todos contra todos
var nome := ""
var vida := 100
var vida_max := 100
var velocidade := 5.0
var armas: Array = []            ## registros do catálogo (Dictionary), um por espaço
var espaco := 0
var fase := Fase.LIVRE
var tempo_fase := 0.0
var dir_golpe := Vector3.FORWARD
var dir_esquiva := Vector3.ZERO
var desde_esquiva := 999.0
var combate: Dictionary          ## bloco "combat" do catálogo
var _atingidos := {}
var ultima_recusa := ""          ## motivo do último comando recusado (para testes e depuração)


func _init(ator: Dictionary, catalogo: Catalogo) -> void:
	uid = _proximo_uid
	_proximo_uid += 1
	nome = ator.get("name", "")
	vida_max = int(ator.hp)
	vida = vida_max
	velocidade = float(ator.speed_mps)
	combate = catalogo.dados.combat
	for id in ator.weapons:
		armas.append(catalogo.arma(id))


func arma_atual() -> Dictionary:
	if armas.is_empty():
		return {}
	return armas[espaco]


func vivo() -> bool:
	return fase != Fase.MORTO


func livre() -> bool:
	return fase == Fase.LIVRE


func em_golpe() -> bool:
	return fase == Fase.PREPARO or fase == Fase.ATIVA or fase == Fase.RECUPERACAO


func pode_atingir(outro: EstadoCombate) -> bool:
	return equipe < 0 or outro.equipe != equipe


func fator_dano_recebido() -> float:
	return 1.0


## Aplica os comandos do passo. Ataque, esquiva e troca só no estado livre.
## `frente`: direção atual do corpo, usada para travar o golpe.
func aplicar(intencao: Intencao, frente: Vector3) -> void:
	if not vivo():
		return
	if fase == Fase.GUARDA and not intencao.guardar:
		fase = Fase.LIVRE
		tempo_fase = 0.0
	if intencao.trocar >= 0:
		trocar_arma(intencao.trocar)
	if intencao.esquivar:
		esquivar(intencao.mover if intencao.mover.length_squared() > 0.01 else -frente)
	if intencao.atacar:
		atacar(frente)
	if intencao.guardar and fase == Fase.LIVRE:
		fase = Fase.GUARDA
		tempo_fase = 0.0


func atacar(frente: Vector3) -> bool:
	if not livre():
		ultima_recusa = "ataque fora do estado livre (%s)" % NOMES_FASE[fase]
		return false
	if armas.is_empty():
		ultima_recusa = "sem arma"
		return false
	fase = Fase.PREPARO
	tempo_fase = 0.0
	dir_golpe = Regras.horizontal(frente).normalized()
	_atingidos.clear()
	return true


func trocar_arma(i: int) -> bool:
	if not livre():
		ultima_recusa = "troca fora do estado livre (%s)" % NOMES_FASE[fase]
		return false
	if i < 0 or i >= armas.size() or armas[i].is_empty():
		ultima_recusa = "espaço vazio"
		return false
	espaco = i
	return true


func esquivar(direcao: Vector3) -> bool:
	if not livre():
		ultima_recusa = "esquiva fora do estado livre (%s)" % NOMES_FASE[fase]
		return false
	if desde_esquiva < combate.dodge_cooldown_s - 0.0001:
		ultima_recusa = "esquiva em recarga"
		return false
	fase = Fase.ESQUIVA
	tempo_fase = 0.0
	desde_esquiva = 0.0
	dir_esquiva = Regras.horizontal(direcao).normalized()
	return true


## Avança os tempos. Devolve true se a janela ativa começou neste passo.
func avancar(delta: float) -> bool:
	desde_esquiva += delta
	if not vivo():
		return false
	tempo_fase += delta
	var arma := arma_atual()
	var comecou_ativa := false
	# Pequena folga evita perder um passo por erro de ponto flutuante (0,1 s = 6 passos a 60 Hz).
	const EPS := 0.0001
	match fase:
		Fase.PREPARO:
			if tempo_fase >= arma.windup_s - EPS:
				tempo_fase -= arma.windup_s
				fase = Fase.ATIVA
				comecou_ativa = true
		Fase.ATIVA:
			if tempo_fase >= arma.active_s - EPS:
				tempo_fase -= arma.active_s
				fase = Fase.RECUPERACAO
		Fase.RECUPERACAO:
			if tempo_fase >= arma.recovery_s - EPS:
				fase = Fase.LIVRE
				tempo_fase = 0.0
		Fase.ESQUIVA:
			if tempo_fase >= combate.dodge_s - EPS:
				fase = Fase.LIVRE
				tempo_fase = 0.0
	return comecou_ativa


## Velocidade horizontal que o corpo deve ter neste passo.
func velocidade_desejada(mover: Vector3) -> Vector3:
	match fase:
		Fase.MORTO:
			return Vector3.ZERO
		Fase.ESQUIVA:
			return dir_esquiva * (combate.dodge_m / combate.dodge_s)
		Fase.PREPARO, Fase.ATIVA, Fase.RECUPERACAO:
			return mover.limit_length(1.0) * velocidade * combate.attack_move_factor
	return mover.limit_length(1.0) * velocidade


## Fração da fase atual (0 a 1), para animação.
func progresso_fase() -> float:
	var arma := arma_atual()
	var dur := 1.0
	match fase:
		Fase.PREPARO: dur = arma.windup_s
		Fase.ATIVA: dur = arma.active_s
		Fase.RECUPERACAO: dur = arma.recovery_s
		Fase.ESQUIVA: dur = combate.dodge_s
	return clampf(tempo_fase / maxf(dur, 0.001), 0.0, 1.0)


func ja_atingiu(alvo_uid: int) -> bool:
	return _atingidos.has(alvo_uid)


func marcar_atingido(alvo_uid: int) -> void:
	_atingidos[alvo_uid] = true


func receber_dano(d: int) -> void:
	vida = maxi(vida - d, 0)


func morrer() -> void:
	fase = Fase.MORTO
	tempo_fase = 0.0
