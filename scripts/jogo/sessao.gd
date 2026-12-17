extends Node
## Autoload: configuração escolhida no menu, passada para a cena da partida.

const PADRAO := {"modo": "duelo", "mapa": "map.patio", "ator": "actor.duelista", "participantes": 2, "dificuldade": "", "zona": "", "loot": false, "semente": 0, "so_bots": false, "modelo": "cavaleiro"}

var config: Dictionary = PADRAO.duplicate()


func battle_royale(bots: int, dificuldade: String, com_zona: bool, mapa := "map.vale") -> Dictionary:
	return {"modo": "battle_royale", "mapa": mapa, "ator": "actor.sobrevivente", "participantes": bots + 1, "dificuldade": dificuldade,
		"zona": "zone.padrao" if com_zona else "", "loot": true, "semente": 0, "so_bots": false, "modelo": "cavaleiro"}
