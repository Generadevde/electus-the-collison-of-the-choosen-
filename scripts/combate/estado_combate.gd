class_name EstadoCombate
extends RefCounted
## Estado de combate de um participante. Criado a partir do registro do ator; o registro não muda.

enum Fase { LIVRE, GUARDA, PREPARO, ATIVA, RECUPERACAO, ESQUIVA, MORTO, USO, CONJURA }
const NOMES_FASE := ["livre", "guarda", "preparo", "ativa", "recuperação", "esquiva", "morto", "uso", "conjuração"]

static var _proximo_uid := 1

var uid: int
var equipe := -1                 ## -1 = todos contra todos
var nome := ""
var vida := 100
var vida_max := 100
var velocidade := 5.0
var protecao := 0                ## barra azul: absorve o dano antes da vida
var protecao_max := 100
var armas: Array = [{}, {}]      ## registros do catálogo, um por espaço; {} = vazio
var armas_uid: Array = [0, 0]    ## identidade do item apanhado (para nunca duplicar)
var utils: Array = [{}, {}]      ## {uid, ref, qtd, reg} por espaço; {} = vazio
var util_em_uso := -1
var magias: Array = []           ## registros das magias equipadas (até 3); vazio = partida sem magia
var recargas: Array = [0.0, 0.0, 0.0]
var energia := 0.0
var conjurando := -1
var conjurou := -1               ## magia que terminou neste passo; o CombatResolver aplica o efeito
var escudo := 0                  ## domo temporário: absorve antes da proteção
var escudo_s := 0.0
var escudo_cor := ""             ## cor do domo, quando vem de um elemento
var empurrao := Vector3.ZERO
var empurrao_s := 0.0
var lento_s := 0.0               ## estado temporário: anda mais devagar
var lento_fator := 1.0
var queima_s := 0.0              ## fogo: dano aos poucos
var queima := {}                 ## {dps, por, magia}
var _queima_acum := 0.0
var congelado_s := 0.0           ## gelo: não faz nada
var preso_s := 0.0               ## raízes: não sai do lugar, mas luta
var _frio := 0.0                 ## pancadas de gelo seguidas; duas congelam
var _raiz := 0.0
var _imune_gelo_s := 0.0
var _imune_raiz_s := 0.0
var avanco := Vector3.ZERO       ## velocidade do avanço mágico
var avanco_s := 0.0
var canal_s := 0.0               ## raio contínuo saindo: só anda devagar e mira
var cego_s := 0.0                ## sombra: enxerga menos longe
var cego_fator := 1.0
var revelado_s := 0.0            ## luz: os adversários sabem onde está
var escudo_magia := {}           ## escudo com elemento: quem bate leva de volta
var segurando := false           ## mantém o botão da magia: carrega as que têm esse toque
var carga := 0.0                 ## quanto carregou a magia que acabou de sair (0 a 1)
var ligadas: Array = [false, false, false]  ## passivas ligadas agora
var bonus := {}                  ## das passivas e das torres: recalculado a cada passo
var modo: Array = [0, 0]         ## modo de uso de cada arma forjada (0 = normal)
var pente: Array = [0, 0]        ## tiros que restam em cada arma com pente
var recarga_arma: Array = [0.0, 0.0]  ## segundos até o pente encher
var tiros := 0                   ## tiros que saem neste passo; o CombatResolver dispara
var disparos := 0                ## total de tiros dados, para o coice da câmera
var _tiros_dados := 0
var _armas_vistas := ["", ""]
var _no_modo := {}               ## arma já convertida para o modo, por "id/modo"
var traje := {}                  ## soma do que está vestido (Forja.somar)
var passivas_traje: Array = []
var itens_traje: Array = []
var ativa_traje := ""
var ativas_s := {}               ## habilidade ativa -> segundos até poder usar de novo
var ativa_saiu := ""             ## habilidade usada neste passo; o CombatResolver aplica
var correndo := false            ## corrida (Shift): só andando para a frente, fora do golpe e da guarda
var agachado := false            ## mais baixo e mais lento
var pulou := false               ## saiu do chão neste passo
var pulos := 0                   ## total de pulos, para o visual não perder nenhum
var folego := 100.0              ## correr, esquivar, golpe pesado e aparar golpes na guarda gastam; volta parado
var _sem_gastar := 0.0
var atordoado_s := 0.0           ## guarda quebrada: um instante sem poder agir
var guardas_quebradas := 0       ## total, para o visual e o som
var segurando_ataque := false    ## mantém o botão de atacar: o golpe corpo a corpo carrega
var pesado := false              ## o golpe em andamento saiu carregado
var seguidos := 0                ## acertos, para a passiva do quarto golpe
var embalo := 0.0                ## % de pressa ganha com acertos
var embalo_s := 0.0
var _segunda_usada := false
var _folego_s := 0.0
var _sobra_vida := 0.0
var _sobra_prot := 0.0
var _prox_escudo := 0.0
var paralisado_cor := ""         ## parado por um toque, e não pelo gelo
var firme := false               ## não é empurrado nem interrompido
var raio := 0.4                  ## metade da largura do corpo
var escala := 1.0
var desarmado: Dictionary        ## arma usada quando o espaço está vazio
var espaco := 0
var fase := Fase.LIVRE
var tempo_fase := 0.0
var planando := false            ## queda aérea: só dirige a descida até tocar o chão
var dir_golpe := Vector3.FORWARD
var dir_esquiva := Vector3.ZERO
var desde_esquiva := 999.0
var combate: Dictionary          ## bloco "combat" do catálogo
var _atingidos := {}
var golpes := 0                  ## golpes iniciados
var ultimo_uso := ""
var usados := 0                  ## utilitários gastos na partida
var sem_energia := 0             ## vezes que pediu magia sem ter energia (para o aviso sonoro)
var ultima_recusa := ""          ## motivo do último comando recusado (para testes e depuração)


func _init(ator: Dictionary, catalogo: Catalogo) -> void:
	uid = _proximo_uid
	_proximo_uid += 1
	nome = ator.get("name", "")
	vida_max = int(ator.hp)
	vida = vida_max
	velocidade = float(ator.speed_mps)
	combate = catalogo.dados.combat
	folego = float(combate.get("stamina_max", 100.0))
	protecao = int(ator.get("armor", 0))
	protecao_max = int(ator.get("armor_max", 100))
	firme = ator.get("steady", false)
	raio = ator.get("radius_m", combate.capsule_radius_m)
	escala = ator.get("scale", 1.0)
	desarmado = catalogo.arma(combate.unarmed_weapon)
	for i in ator.weapons.size():
		armas[i] = catalogo.arma(ator.weapons[i])
	if ator.has("gear"):
		vestir(ator.gear)


func arma_atual() -> Dictionary:
	var a: Dictionary = armas[espaco]
	if a.is_empty():
		return desarmado
	if modo[espaco] == 0 or not a.has("modes"):
		return a
	var k := "%s/%d" % [a.id, modo[espaco]]
	if not _no_modo.has(k):
		_no_modo[k] = Forja.no_modo(a, modo[espaco])
	return _no_modo[k]


# --- Peças forjadas ---

func vestir(itens: Array) -> void:
	vida_max -= int(traje.get("vida", 0.0))
	protecao = maxi(protecao - int(traje.get("prot", 0.0)), 0)
	itens_traje = itens
	traje = Forja.somar(itens)
	passivas_traje = itens.map(func(i): return i.get("passive", "")).filter(func(p): return p != "")
	ativa_traje = ""
	for i in itens:
		if ativa_traje == "":
			ativa_traje = i.get("active", "")
	vida_max += int(traje.get("vida", 0.0))
	vida = vida_max
	protecao = mini(protecao + int(traje.get("prot", 0.0)), maxi(protecao_max, 100))


## Vida em porcentagem, como a jornada guarda.
func vida_pct() -> int:
	return 0 if vida <= 0 else maxi(roundi(vida * 100.0 / vida_max), 1)


func trocar_modo() -> bool:
	var a: Dictionary = armas[espaco]
	if not livre() or not a.has("modes"):
		return false
	modo[espaco] = (modo[espaco] + 1) % (a.modes.size() + 1)
	return true


func recarregar() -> bool:
	var a := arma_atual()
	if not vivo() or not a.has("mag") or pente[espaco] >= a.mag or recarga_arma[espaco] > 0.0:
		return false
	recarga_arma[espaco] = a.reload_s
	return true


func encher_pente() -> void:
	if armas[espaco].has("mag"):
		pente[espaco] = int(armas[espaco].mag)
		recarga_arma[espaco] = 0.0


## 0: da arma na mão. 1: do que está vestido.
func habilidade(qual: int) -> String:
	return ativa_traje if qual == 1 else arma_atual().get("active", "")


func usar_ativa(qual: int) -> bool:
	var h := habilidade(qual)
	if h == "" or not livre() or ativas_s.get(h, 0.0) > 0.0:
		return false
	ativas_s[h] = Forja.achar("actives", h).cooldown_s
	ativa_saiu = h
	return true


## Pente e modo acompanham a arma: ao trocar de arma no espaço, começam de novo.
func _cuidar_das_armas(delta: float) -> void:
	for i in 2:
		var id: String = armas[i].get("id", "")
		if id != _armas_vistas[i]:
			_armas_vistas[i] = id
			modo[i] = 0
			recarga_arma[i] = 0.0
			pente[i] = int(armas[i].get("mag", 0))
	if recarga_arma[espaco] > 0.0:
		recarga_arma[espaco] = maxf(recarga_arma[espaco] - delta, 0.0)
		if recarga_arma[espaco] == 0.0:
			pente[espaco] = int(armas[espaco].get("mag", 0))
	for h in ativas_s:
		ativas_s[h] = maxf(ativas_s[h] - delta, 0.0)
	embalo_s = maxf(embalo_s - delta, 0.0)
	if embalo_s == 0.0:
		embalo = 0.0
	_folego_s = maxf(_folego_s - delta, 0.0)


func vivo() -> bool:
	return fase != Fase.MORTO


func livre() -> bool:
	return fase == Fase.LIVRE and not planando and congelado_s <= 0.0 and avanco_s <= 0.0 and canal_s <= 0.0 and atordoado_s <= 0.0


func gastar_folego(q: float) -> void:
	folego = maxf(folego - q, 0.0)
	_sem_gastar = 0.0


## O golpe está segurado além do preparo, juntando força.
func carregando() -> bool:
	return fase == Fase.PREPARO and not a_distancia() and tempo_fase > arma_atual().windup_s


## Aparar na guarda gasta fôlego, conforme o dano (o pesado gasta mais). Sem fôlego, a guarda quebra: o golpe entra
## inteiro e quem defendia fica atordoado um instante. Devolve true se a guarda aguentou.
func aparar(dano: float, golpe_pesado: bool) -> bool:
	var custo: float = dano * combate.guard_stamina_factor * (combate.heavy_guard_factor if golpe_pesado else 1.0)
	if folego >= custo:
		gastar_folego(custo)
		return true
	folego = 0.0
	_sem_gastar = 0.0
	atordoado_s = combate.guard_break_s
	fase = Fase.LIVRE
	tempo_fase = 0.0
	guardas_quebradas += 1
	return false


func em_golpe() -> bool:
	return fase == Fase.PREPARO or fase == Fase.ATIVA or fase == Fase.RECUPERACAO


func pode_atingir(outro: EstadoCombate) -> bool:
	return equipe < 0 or outro.equipe != equipe


func fator_dano_recebido() -> float:
	return 1.0


func a_distancia() -> bool:
	return arma_atual().get("kind", "melee") == "projectile"


## Arco e fator da guarda: da arma, se ela tiver os seus (escudo), ou os gerais.
func guarda() -> Dictionary:
	return arma_atual().get("guard", {"arc_deg": combate.guard_arc_deg, "damage_factor": combate.guard_damage_factor})


func equipar_magias(lista: Array) -> void:
	magias = lista.slice(0, 3)
	ligadas = [false, false, false]
	recargas = [0.0, 0.0, 0.0]
	energia = energia_max()


func energia_max() -> float:
	return combate.energy_max + traje.get("energia", 0.0) + arma_atual().get("energy", 0.0)


## Energia que as passivas ligadas gastam por segundo.
func gasto_passivas() -> float:
	var g := 0.0
	for i in magias.size():
		if ligadas[i]:
			g += magias[i].passive.drain_ps
	return g


## Liga ou desliga uma passiva. Não ocupa as mãos: vale em qualquer momento em que se esteja de pé.
func alternar_passiva(i: int) -> bool:
	if ligadas[i]:
		ligadas[i] = false
		recargas[i] = magias[i].cooldown_s
		return true
	if recargas[i] > 0.0 or energia < magias[i].cost:
		ultima_recusa = "passiva em recarga ou sem energia"
		return false
	energia -= magias[i].cost
	ligadas[i] = true
	return true


func conjurar(i: int) -> bool:
	if vivo() and not planando and i >= 0 and i < magias.size() and magias[i].operation == "passive":
		return alternar_passiva(i)
	if not livre():
		ultima_recusa = "magia fora do estado livre (%s)" % NOMES_FASE[fase]
		return false
	if i < 0 or i >= magias.size() or recargas[i] > 0.0:
		ultima_recusa = "magia em recarga ou espaço vazio"
		return false
	if energia < magias[i].cost:
		ultima_recusa = "energia insuficiente"
		sem_energia += 1
		return false
	fase = Fase.CONJURA
	tempo_fase = 0.0
	conjurando = i
	return true


func receber_escudo(quanto: int, segundos: float, cor := "") -> void:
	escudo_cor = cor
	escudo = maxi(escudo, quanto)
	escudo_s = maxf(escudo_s, segundos)


## `quanto`: porcentagem de velocidade perdida. Vale o mais forte; a duração não soma.
func deixar_lento(quanto: float, segundos: float) -> void:
	var f := clampf(1.0 - quanto / 100.0, 0.1, 1.0)
	lento_fator = minf(lento_fator, f) if lento_s > 0.0 else f
	lento_s = maxf(lento_s, segundos)


func queimar(dps: float, segundos: float, por: Node3D, magia: String) -> void:
	if segundos <= 0.0:
		return
	if congelado_s > 0.0 and paralisado_cor == "" or lento_s > 0.0:
		congelado_s = 0.0 if paralisado_cor == "" else congelado_s  # o calor derrete o gelo
		lento_s = 0.0
		_frio = 0.0
	queima = {"dps": maxf(dps, queima.get("dps", 0.0)) if queima_s > 0.0 else dps, "por": por, "magia": magia}
	queima_s = maxf(queima_s, segundos)


## Dano do fogo a cada meio segundo. Vazio quando não é hora.
func passo_queima(delta: float) -> Dictionary:
	if queima_s <= 0.0 or not vivo():
		_queima_acum = 0.0
		return {}
	queima_s = maxf(queima_s - delta, 0.0)
	_queima_acum += delta
	if _queima_acum < 0.5 - 0.0001:
		return {}
	_queima_acum -= 0.5
	return {"dano": maxi(roundi(queima.dps * 0.5), 1), "por": queima.por, "magia": queima.magia}


## Gelo: apaga o fogo, deixa lento e, na segunda pancada seguida, congela.
func esfriar(quanto: float, segundos: float, congela_s: float, imune_s: float, peso: float) -> void:
	queima_s = 0.0
	_frio = (_frio if lento_s > 0.0 else 0.0) + peso
	deixar_lento(quanto, segundos)
	if _frio >= 2.0 and _imune_gelo_s <= 0.0 and not firme:
		_frio = 0.0
		congelado_s = congela_s
		paralisado_cor = ""
		_imune_gelo_s = congela_s + imune_s
		_interromper()


## Toque "paralisar": para na hora. Divide a imunidade com o gelo, para ninguém ficar preso sem fim.
func paralisar(segundos: float, imune_s: float, cor: String) -> void:
	if firme or _imune_gelo_s > 0.0:
		return
	paralisado_cor = cor
	congelado_s = segundos
	_imune_gelo_s = segundos + imune_s
	_interromper()


func roubar(quanto: float) -> void:
	_sobra_vida += quanto
	if _sobra_vida >= 1.0:
		curar(floorf(_sobra_vida))
		_sobra_vida -= floorf(_sobra_vida)


## Bônus que agem com o tempo: vida, proteção e escudo.
func _passo_bonus(delta: float) -> void:
	if bonus.has("regen_hps"):
		roubar(bonus.regen_hps * delta)
	if bonus.has("armor_hps") and protecao < minf(bonus.armor_cap, protecao_max):
		_sobra_prot += bonus.armor_hps * delta
		if _sobra_prot >= 1.0:
			protecao += 1
			_sobra_prot -= 1.0
	if bonus.has("shield"):
		_prox_escudo -= delta
		if _prox_escudo <= 0.0:
			_prox_escudo = bonus.shield_every_s
			receber_escudo(roundi(bonus.shield), bonus.shield_every_s * 0.7, bonus.cor)


func prender(segundos: float, imune_s: float, peso: float) -> void:
	_raiz += peso
	if _raiz >= 1.0 and _imune_raiz_s <= 0.0 and not firme:
		_raiz = 0.0
		preso_s = segundos
		_imune_raiz_s = segundos + imune_s


func _interromper() -> void:
	canal_s = 0.0
	if vivo() and not planando:
		fase = Fase.LIVRE
		tempo_fase = 0.0
		util_em_uso = -1
		conjurando = -1


func cegar(segundos: float, fator: float) -> void:
	cego_s = maxf(cego_s, segundos)
	cego_fator = fator


## Terra: para o golpe, a guarda, o uso ou a magia no meio.
func abalar() -> void:
	if not firme and fase in [Fase.GUARDA, Fase.PREPARO, Fase.USO, Fase.CONJURA]:
		_interromper()


func avancar_com_magia(v: Vector3, segundos: float) -> void:
	avanco = v
	avanco_s = segundos
	preso_s = 0.0  # arranca as raízes


func curar(quanto: float) -> void:
	if vivo():
		vida = mini(vida + int(quanto), vida_max)


## Empurra por `metros`. Sem guarda, interrompe preparo, uso e conjuração.
func empurrar(dir: Vector3, metros: float, interrompe: bool) -> void:
	if firme:
		return
	metros *= 1.0 - minf(bonus.get("steady_pct", 0.0), 90.0) / 100.0
	empurrao_s = combate.push_s
	empurrao = Regras.horizontal(dir).normalized() * metros / empurrao_s
	if interrompe:
		canal_s = 0.0
	if interrompe and fase in [Fase.PREPARO, Fase.USO, Fase.CONJURA]:
		fase = Fase.LIVRE
		tempo_fase = 0.0
		util_em_uso = -1
		conjurando = -1


func reviver() -> void:
	folego = combate.stamina_max
	atordoado_s = 0.0
	pesado = false
	escudo = 0
	escudo_s = 0.0
	empurrao_s = 0.0
	lento_s = 0.0
	queima_s = 0.0
	congelado_s = 0.0
	preso_s = 0.0
	avanco_s = 0.0
	canal_s = 0.0
	cego_s = 0.0
	revelado_s = 0.0
	escudo_magia = {}
	_frio = 0.0
	_raiz = 0.0
	_imune_gelo_s = 0.0
	_imune_raiz_s = 0.0
	conjurando = -1
	recargas = [0.0, 0.0, 0.0]
	ligadas = [false, false, false]
	energia = energia_max()
	_armas_vistas = ["", ""]
	ativas_s = {}
	ativa_saiu = ""
	seguidos = 0
	embalo = 0.0
	_segunda_usada = false
	_folego_s = 0.0
	bonus = {}
	_prox_escudo = 0.0
	vida = vida_max
	fase = Fase.LIVRE
	tempo_fase = 0.0
	util_em_uso = -1
	desde_esquiva = 999.0
	_atingidos.clear()


## Aplica os comandos do passo. Ataque, esquiva e troca só no estado livre.
## `frente`: direção atual do corpo, usada para travar o golpe.
func aplicar(intencao: Intencao, frente: Vector3) -> void:
	segurando = intencao.segurar
	segurando_ataque = intencao.atacando
	if not vivo() or planando or congelado_s > 0.0:
		return
	if atordoado_s > 0.0:
		return
	if fase == Fase.GUARDA and not intencao.guardar:
		fase = Fase.LIVRE
		tempo_fase = 0.0
	if intencao.trocar >= 0:
		trocar_arma(intencao.trocar)
	if intencao.esquivar:
		esquivar(intencao.mover if intencao.mover.length_squared() > 0.01 else -frente)
	if intencao.trocar_modo:
		trocar_modo()
	if intencao.recarregar:
		recarregar()
	if intencao.atacar or intencao.atacando and livre() and arma_atual().get("auto", false):
		atacar(frente)
	if intencao.ativa >= 0:
		usar_ativa(intencao.ativa)
	if intencao.usar >= 0:
		usar_util(intencao.usar)
	if intencao.conjurar >= 0:
		conjurar(intencao.conjurar)
	if intencao.guardar and fase == Fase.LIVRE and not a_distancia():
		fase = Fase.GUARDA
		tempo_fase = 0.0


func atacar(frente: Vector3) -> bool:
	if not livre():
		ultima_recusa = "ataque fora do estado livre (%s)" % NOMES_FASE[fase]
		return false
	if arma_atual().has("mag") and _armas_vistas[espaco] == armas[espaco].id and (recarga_arma[espaco] > 0.0 or pente[espaco] <= 0):
		ultima_recusa = "recarregando"
		recarregar()
		return false
	fase = Fase.PREPARO
	tempo_fase = 0.0
	pesado = false
	dir_golpe = Regras.horizontal(frente).normalized()
	_atingidos.clear()
	golpes += 1
	return true


func trocar_arma(i: int) -> bool:
	if not livre():
		ultima_recusa = "troca fora do estado livre (%s)" % NOMES_FASE[fase]
		return false
	if i < 0 or i >= armas.size():
		ultima_recusa = "espaço vazio"
		return false
	espaco = i
	return true


## Começa a usar um utilitário. O efeito só vem no fim, se não morrer antes.
func usar_util(i: int) -> bool:
	if not livre():
		ultima_recusa = "uso fora do estado livre (%s)" % NOMES_FASE[fase]
		return false
	if i < 0 or i >= utils.size() or utils[i].is_empty():
		ultima_recusa = "utilitário vazio"
		return false
	if not util_serve(utils[i].reg):
		ultima_recusa = "já está cheio"
		return false
	fase = Fase.USO
	tempo_fase = 0.0
	util_em_uso = i
	return true


func util_serve(reg: Dictionary) -> bool:
	return vida < vida_max if reg.effect == "heal" else protecao < protecao_max


func _concluir_uso() -> void:
	var u: Dictionary = utils[util_em_uso]
	if u.reg.effect == "heal":
		vida = mini(vida + int(u.reg.amount), vida_max)
	else:
		protecao = mini(protecao + int(u.reg.amount), protecao_max)
	ultimo_uso = u.reg.effect
	u.qtd -= 1
	usados += 1
	if u.qtd <= 0:
		utils[util_em_uso] = {}
	util_em_uso = -1


func esquivar(direcao: Vector3) -> bool:
	if not livre():
		ultima_recusa = "esquiva fora do estado livre (%s)" % NOMES_FASE[fase]
		return false
	if preso_s > 0.0:
		ultima_recusa = "preso por raízes"
		return false
	if desde_esquiva < combate.dodge_cooldown_s * traje.get("esquiva", 1.0) - 0.0001:
		ultima_recusa = "esquiva em recarga"
		return false
	if folego < combate.dodge_stamina:
		ultima_recusa = "sem fôlego"
		return false
	gastar_folego(combate.dodge_stamina)
	fase = Fase.ESQUIVA
	tempo_fase = 0.0
	desde_esquiva = 0.0
	dir_esquiva = Regras.horizontal(direcao).normalized()
	return true


## Avança os tempos. Devolve true se a janela ativa começou neste passo.
func avancar(delta: float) -> bool:
	desde_esquiva += delta
	conjurou = -1
	tiros = 0
	if not vivo():
		return false
	_cuidar_das_armas(delta)
	empurrao_s = maxf(empurrao_s - delta, 0.0)
	lento_s = maxf(lento_s - delta, 0.0)
	congelado_s = maxf(congelado_s - delta, 0.0)
	preso_s = maxf(preso_s - delta, 0.0)
	avanco_s = maxf(avanco_s - delta, 0.0)
	canal_s = maxf(canal_s - delta, 0.0)
	cego_s = maxf(cego_s - delta, 0.0)
	revelado_s = maxf(revelado_s - delta, 0.0)
	_imune_gelo_s = maxf(_imune_gelo_s - delta, 0.0)
	_imune_raiz_s = maxf(_imune_raiz_s - delta, 0.0)
	_raiz = maxf(_raiz - delta * 0.25, 0.0)
	atordoado_s = maxf(atordoado_s - delta, 0.0)
	if correndo:
		gastar_folego(combate.sprint_stamina_ps * delta)
	_sem_gastar += delta
	if _sem_gastar >= combate.stamina_delay_s:
		folego = minf(folego + combate.stamina_regen * delta, combate.stamina_max)
	if not magias.is_empty():
		var gasto := gasto_passivas()
		energia = clampf(energia + (combate.energy_regen + traje.get("regen", 0.0) + arma_atual().get("energy_regen", 0.0) if gasto == 0.0 else -gasto) * delta, 0.0, energia_max())
		if gasto > 0.0 and energia <= 0.0:
			for i in magias.size():
				if ligadas[i]:
					alternar_passiva(i)
		for i in 3:
			recargas[i] = maxf(recargas[i] - delta * (1.0 + bonus.get("recharge_pct", 0.0) / 100.0), 0.0)
	if not bonus.is_empty():
		_passo_bonus(delta)
	if escudo_s > 0.0:
		escudo_s = maxf(escudo_s - delta, 0.0)
		if escudo_s == 0.0:
			escudo = 0
	tempo_fase += delta * (1.0 + embalo / 100.0 if em_golpe() else 1.0)
	var arma := arma_atual()
	var comecou_ativa := false
	# Pequena folga evita perder um passo por erro de ponto flutuante (0,1 s = 6 passos a 60 Hz).
	const EPS := 0.0001
	match fase:
		Fase.PREPARO:
			var alem: float = tempo_fase - arma.windup_s
			# segurando o botão, o golpe corpo a corpo fica armado até carregar (ataque pesado) ou até soltar
			var segura: bool = segurando_ataque and not a_distancia() and alem < combate.heavy_charge_s - EPS and folego >= combate.heavy_stamina
			if alem >= -EPS and not segura:
				pesado = not a_distancia() and alem >= combate.heavy_charge_s - EPS
				if pesado:
					gastar_folego(combate.heavy_stamina)
				tempo_fase = alem if alem < delta + EPS else 0.0
				fase = Fase.ATIVA
				comecou_ativa = true
				_tiros_dados = 0
				_soltar_tiros(arma)
		Fase.ATIVA:
			_soltar_tiros(arma)
			if tempo_fase >= arma.active_s - EPS:
				tempo_fase -= arma.active_s
				fase = Fase.RECUPERACAO
		Fase.RECUPERACAO:
			if tempo_fase >= recuperacao(arma) - EPS:
				fase = Fase.LIVRE
				tempo_fase = 0.0
		Fase.USO:
			if tempo_fase >= utils[util_em_uso].reg.use_s - EPS:
				_concluir_uso()
				fase = Fase.LIVRE
				tempo_fase = 0.0
		Fase.CONJURA:
			var passou: float = tempo_fase - magias[conjurando].cast_s
			var segura: float = Magia.toque(magias[conjurando], "carregar").get("hold_s", 0.0)
			if passou >= -EPS and not (segurando and passou < segura):
				carga = clampf(passou / segura, 0.0, 1.0) if segura > 0.0 else 0.0
				conjurou = conjurando
				energia -= magias[conjurando].cost
				recargas[conjurando] = magias[conjurando].cooldown_s
				conjurando = -1
				fase = Fase.LIVRE
				tempo_fase = 0.0
		Fase.ESQUIVA:
			if tempo_fase >= combate.dodge_s - EPS:
				fase = Fase.LIVRE
				tempo_fase = 0.0
	return comecou_ativa


## Uma rajada espalha os tiros pela janela ativa; a arma comum dá um só.
func _soltar_tiros(arma: Dictionary) -> void:
	if arma.kind != "projectile":
		return
	var total := int(arma.get("burst", 1))
	var devidos := mini(1 + int(tempo_fase / 0.07 + 0.001), total)
	if arma.has("mag"):
		devidos = mini(devidos, _tiros_dados + pente[espaco])
	if tempo_fase >= arma.active_s - 0.0001:
		devidos = mini(total, _tiros_dados + pente[espaco]) if arma.has("mag") else total
	var novos := devidos - _tiros_dados
	if novos <= 0:
		return
	tiros += novos
	_tiros_dados += novos
	disparos += novos
	if arma.has("mag"):
		pente[espaco] = maxi(pente[espaco] - novos * int(arma.get("ammo", 1)), 0)
		if pente[espaco] == 0:
			recarregar()


## Velocidade horizontal que o corpo deve ter neste passo.
func velocidade_desejada(mover: Vector3) -> Vector3:
	if vivo() and avanco_s > 0.0:
		return avanco
	if vivo() and (congelado_s > 0.0 or preso_s > 0.0):
		return empurrao if empurrao_s > 0.0 else Vector3.ZERO
	var velocidade: float = self.velocidade * (1.0 + bonus.get("speed_pct", 0.0) / 100.0)
	if lento_s > 0.0 and fase != Fase.ESQUIVA and empurrao_s <= 0.0 and not planando:
		mover = mover.limit_length(1.0) * lento_fator
	if planando and vivo():
		return mover.limit_length(1.0) * combate.drop_glide_mps
	if atordoado_s > 0.0 and vivo():
		return mover.limit_length(1.0) * velocidade * 0.35
	if empurrao_s > 0.0 and vivo():
		return empurrao
	if canal_s > 0.0 and vivo():
		return mover.limit_length(1.0) * velocidade * combate.use_move_factor
	match fase:
		Fase.MORTO:
			return Vector3.ZERO
		Fase.ESQUIVA:
			return dir_esquiva * (combate.dodge_m / combate.dodge_s)
		Fase.PREPARO, Fase.ATIVA, Fase.RECUPERACAO:
			return mover.limit_length(1.0) * velocidade * combate.attack_move_factor * (combate.crouch_factor if agachado else 1.0)
		Fase.USO, Fase.CONJURA:
			return mover.limit_length(1.0) * velocidade * combate.use_move_factor
	var fator := 1.0
	if agachado:
		fator = combate.crouch_factor
	elif correndo:
		fator = combate.sprint_factor
	return mover.limit_length(1.0) * velocidade * fator


## Pode sair do chão agora: livre ou na guarda, sem estar preso, congelado, planando ou em avanço.
func pode_pular() -> bool:
	return vivo() and atordoado_s <= 0.0 and (fase == Fase.LIVRE or fase == Fase.GUARDA) and not planando and congelado_s <= 0.0 and preso_s <= 0.0 \
		and avanco_s <= 0.0 and canal_s <= 0.0


## Fração da fase atual (0 a 1), para animação.
func progresso_fase() -> float:
	var arma := arma_atual()
	var dur := 1.0
	match fase:
		Fase.PREPARO: dur = arma.windup_s
		Fase.ATIVA: dur = arma.active_s
		Fase.RECUPERACAO: dur = recuperacao(arma)
		Fase.ESQUIVA: dur = combate.dodge_s
		Fase.USO: dur = utils[util_em_uso].reg.use_s
		Fase.CONJURA: dur = magias[conjurando].cast_s
	return clampf(tempo_fase / maxf(dur, 0.001), 0.0, 1.0)


## Recuperação depois do golpe: no corpo a corpo, encurtada pelo fator do catálogo (combate mais rápido sem encurtar o
## preparo, que é o aviso para quem defende). Nas armas de tiro é o ritmo da arma e fica como está.
func recuperacao(arma: Dictionary) -> float:
	return arma.recovery_s * (1.0 if arma.get("kind", "melee") == "projectile" else combate.recovery_factor)


func atingiu_alguem() -> bool:
	return not _atingidos.is_empty()


func ja_atingiu(alvo_uid: int) -> bool:
	return _atingidos.has(alvo_uid)


func marcar_atingido(alvo_uid: int) -> void:
	_atingidos[alvo_uid] = true


func receber_dano(d: int) -> void:
	var no_domo := mini(escudo, d)
	escudo -= no_domo
	if escudo == 0:
		escudo_s = 0.0
	d -= no_domo
	var absorvido := mini(protecao, d)
	protecao -= absorvido
	vida = maxi(vida - (d - absorvido), 0)
	for p in passivas_traje:
		var x := Forja.passiva(p)
		if vida == 0 and x.has("second") and not _segunda_usada:
			_segunda_usada = true
			vida = 1
			receber_escudo(int(x.second), 4.0)
		if vida > 0 and x.has("last") and vida < vida_max * 0.3 and _folego_s <= 0.0:
			_folego_s = x.last_s
			receber_escudo(int(x.last), 6.0)


func morrer() -> void:
	fase = Fase.MORTO
	tempo_fase = 0.0
