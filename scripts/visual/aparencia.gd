class_name Aparencia
extends RefCounted
## Liga IDs do catálogo a modelos e animações. Só apresentação: nenhum número de equilíbrio aqui.

const KIT := "res://assets/kaykit/"
const PERSONAGENS := {
	"cavaleiro": KIT + "personagens/Knight.glb",
	"barbaro": KIT + "personagens/Barbarian.glb",
	"ladina": KIT + "personagens/Rogue.glb",
	"encapuzado": KIT + "personagens/Rogue_Hooded.glb",
	"mago": KIT + "personagens/Mage.glb",
	"esqueleto_guerreiro": KIT + "esqueletos/Skeleton_Warrior.glb",
	"esqueleto_ladino": KIT + "esqueletos/Skeleton_Rogue.glb",
	"esqueleto_mago": KIT + "esqueletos/Skeleton_Mage.glb",
	"esqueleto_lacaio": KIT + "esqueletos/Skeleton_Minion.glb",
}
const ESCALA_PERSONAGEM := 0.75

## Instantes medidos nos arquivos de animação: [início da batida, fim da batida, fim].
## O visual estica cada trecho para durar o preparo, a janela ativa e a recuperação do catálogo.
const GOLPES := {
	"1H_Melee_Attack_Slice_Diagonal": [0.35, 0.49, 1.0],
	"1H_Melee_Attack_Slice_Horizontal": [0.21, 0.42, 1.0],
	"1H_Melee_Attack_Chop": [0.53, 0.66, 1.07],
	"1H_Melee_Attack_Stab": [0.34, 0.48, 1.2],
	"2H_Melee_Attack_Chop": [0.65, 0.88, 1.5],
	"2H_Melee_Attack_Slice": [0.34, 0.50, 1.1],
	"2H_Melee_Attack_Stab": [0.34, 0.50, 1.3],
	"2H_Melee_Attack_Spin": [0.60, 1.35, 2.3],
	"Block_Attack": [0.38, 0.50, 1.0],
	"2H_Ranged_Shoot": [0.10, 0.30, 1.07],
	"1H_Ranged_Shoot": [0.10, 0.30, 1.07],
	"Throw": [0.67, 0.82, 1.3],
	"Spellcast_Shoot": [0.20, 0.36, 0.93],
	"Spellcast_Raise": [0.20, 0.50, 1.4],
}

## modelo da arma -> cena, golpes (alternados), ponta da lâmina (Y local), duas mãos
const ARMAS := {
	"espada": {"cena": KIT + "armas/sword_1handed.gltf", "golpes": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Slice_Horizontal"],
		"ponta": 1.35, "base": 0.35, "guarda": "Blocking", "repouso": "Idle"},
	"martelo": {"cena": "res://assets/electus/martelo.glb", "golpes": ["2H_Melee_Attack_Chop"],
		"ponta": 1.75, "base": 1.1, "guarda": "Blocking", "repouso": "2H_Melee_Idle"},
}


static func modelo_da_arma(arma: Dictionary) -> Dictionary:
	var chave: String = arma.get("model", String(arma.get("id", "")).trim_prefix("weapon."))
	return ARMAS.get(chave, ARMAS["espada"])
