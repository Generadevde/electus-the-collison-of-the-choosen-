extends Node
## Autoload: configuração escolhida no menu, passada para a cena da partida.

const PADRAO := {"modo": "duelo", "mapa": "map.patio", "ator": "actor.duelista", "participantes": 2, "dificuldade": "", "zona": "", "loot": false, "semente": 0, "so_bots": false, "modelo": "cavaleiro", "inicio": "predefinido",
	"armas": [], "magias": false, "equipes": 0, "rodadas": 0, "tempo": 0.0, "retorno": 0.0, "vitoria": "last", "pontos": 0, "itens": [], "assumir": true, "tema": "", "clima": {},
	"personagem": "", "elenco": [], "regime": "equilibrado", "magias_do_jogador": [], "ondas": {}, "mundo": false, "salao": false, "forjadas": true, "traje": [], "torneio": false}

var config: Dictionary = PADRAO.duplicate()
var edicao: EdicaoArena      ## arena aberta no editor; sobrevive ao Testar
var personagem: EdicaoPersonagem
var magia: EdicaoMagia
var efeito: EdicaoEfeito
var arma: EdicaoArma         ## arma aberta no editor
var no_salao := false        ## menu de partida aberto de dentro do mundo
var oficina := false         ## editor de magias aberto na jornada: só as peças conhecidas
var forja := {}              ## peça aberta na bancada do menu
var volta := ""              ## cena para onde a partida volta, se não for o menu


func battle_royale(bots: int, dificuldade: String, com_zona: bool, mapa := "map.vale") -> Dictionary:
	return {"modo": "battle_royale", "mapa": mapa, "ator": "actor.sobrevivente", "participantes": bots + 1, "dificuldade": dificuldade,
		"zona": "zone.padrao" if com_zona else "", "loot": true, "semente": 0, "so_bots": false, "modelo": "cavaleiro", "inicio": "predefinido"}


func treino(arma_id := "weapon.espada") -> Dictionary:
	var c := PADRAO.duplicate()
	c.merge({"modo": "treino", "participantes": 4, "armas": [arma_id, "weapon.espada"], "inicio": "aleatorio"}, true)
	return c


## Configuração de partida a partir de um registro de match_modes.
func de_modo(m: Dictionary) -> Dictionary:
	var c := PADRAO.duplicate()
	var duelo: bool = m.participants == 2 and not m.loot and m.respawn_s == 0
	c.merge({"modo": "duelo" if duelo else "livre", "mapa": m.map, "ator": m.actor, "participantes": int(m.participants), "dificuldade": "difficulty.normal",
		"zona": m.zone, "loot": m.loot, "inicio": m.start, "armas": m.weapons.duplicate(), "magias": m.spells, "equipes": int(m.teams),
		"rodadas": int(m.rounds_to_win), "tempo": float(m.time_s), "retorno": float(m.respawn_s), "vitoria": m.victory,
		"pontos": int(m.score_to_win), "itens": m.items.duplicate()}, true)
	c.nome_modo = m.name
	if m.has("waves"):
		c.merge({"ondas": m.waves.duplicate(true), "equipes": 2, "assumir": false}, true)
	# Sem saque e sem arma inicial ninguém teria com que lutar.
	if not m.loot and c.armas.is_empty() and Dados.catalogo.ator(m.actor).weapons.is_empty():
		c.armas = ["weapon.espada"]
	return c
