extends Node
## Autoload: configuração escolhida no menu, passada para a cena da partida.

const PADRAO := {"modo": "duelo", "mapa": "map.patio", "ator": "actor.duelista", "participantes": 2, "dificuldade": "", "zona": "", "loot": false, "semente": 0, "so_bots": false, "modelo": "cavaleiro", "inicio": "predefinido"}

var config: Dictionary = PADRAO.duplicate()
var edicao: EdicaoArena      ## arena aberta no editor; sobrevive ao Testar
var arma: EdicaoArma         ## arma aberta no editor
var volta := ""              ## cena para onde a partida volta, se não for o menu


func battle_royale(bots: int, dificuldade: String, com_zona: bool, mapa := "map.vale") -> Dictionary:
	return {"modo": "battle_royale", "mapa": mapa, "ator": "actor.sobrevivente", "participantes": bots + 1, "dificuldade": dificuldade,
		"zona": "zone.padrao" if com_zona else "", "loot": true, "semente": 0, "so_bots": false, "modelo": "cavaleiro", "inicio": "predefinido"}


func treino(arma_id := "weapon.espada") -> Dictionary:
	var c := PADRAO.duplicate()
	c.merge({"modo": "treino", "participantes": 4, "armas": [arma_id, "weapon.espada"], "inicio": "aleatorio"}, true)
	return c
