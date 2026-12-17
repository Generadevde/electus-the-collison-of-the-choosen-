class_name Aparencia
extends RefCounted
## Liga IDs do catálogo a modelos e animações. Só apresentação: nenhum número de equilíbrio aqui.

const KIT := "res://assets/kaykit/"
const R := "res://assets/electus/personagens/"
const F := "res://assets/electus/futurista/"
const C := "res://assets/electus/contemporaneo/"
## Corpos só de adversários: não aparecem nas escolhas do jogador.
const INIMIGOS := {"guardiao": R + "guardiao.glb"}
const PERSONAGENS := {
	"cavaleiro": R + "cavaleiro.glb",
	"aventureiro": R + "aventureiro.glb",
	"exploradora": R + "exploradora.glb",
	"androide": R + "androide.glb",
	"lutador": R + "lutador.glb",
	"feiticeira": R + "feiticeira.glb",
	"esqueleto": R + "esqueleto.glb",
	"barbaro": KIT + "personagens/Barbarian.glb",
	"ladina": KIT + "personagens/Rogue.glb",
	"encapuzado": KIT + "personagens/Rogue_Hooded.glb",
	"mago": KIT + "personagens/Mage.glb",
	"esqueleto_guerreiro": KIT + "esqueletos/Skeleton_Warrior.glb",
	"esqueleto_ladino": KIT + "esqueletos/Skeleton_Rogue.glb",
	"esqueleto_mago": KIT + "esqueletos/Skeleton_Mage.glb",
	"esqueleto_lacaio": KIT + "esqueletos/Skeleton_Minion.glb",
	"sentinela": F + "sentinela.glb",
}
const ESCALA_PERSONAGEM := 0.75
## Corpos de proporção adulta. Só as armas do kit foram feitas para mãos grandes, então entram um pouco menores.
const A := "res://assets/electus/armas/"
const I := "res://assets/electus/itens/"
const O := "res://assets/electus/objetos/"
const REALISTAS := ["cavaleiro", "aventureiro", "exploradora", "androide", "lutador", "feiticeira", "esqueleto", "guardiao"]
const ESCALA_ARMA_REALISTA := 0.85
## Cores de tecido sorteadas para os bots não saírem iguais.
const TECIDOS := ["#2f6f6a", "#8c2f2a", "#2d4f94", "#5c3a86", "#a8741f", "#3f6b34", "#8a8f98", "#23262d"]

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
	"Unarmed_Melee_Attack_Punch_A": [0.40, 0.55, 1.2],
	"Unarmed_Melee_Attack_Kick": [0.30, 0.45, 0.93],
	"Throw": [0.67, 0.82, 1.3],
	"Spellcast_Shoot": [0.20, 0.36, 0.93],
	"Spellcast_Raise": [0.20, 0.50, 1.4],
}

## modelo da arma -> cena, golpes (alternados), ponta da lâmina (Y local), duas mãos
const ARMAS := {
	"espada": {"cena": A + "espada.glb", "golpes": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Slice_Horizontal"],
		"ponta": 1.2, "base": 0.3, "guarda": "Blocking", "repouso": "Idle"},
	"martelo": {"cena": A + "martelo.glb", "golpes": ["2H_Melee_Attack_Chop"],
		"ponta": 1.3, "base": 0.7, "guarda": "Blocking", "repouso": "2H_Melee_Idle"},
	"punhos": {"cena": "", "golpes": ["Unarmed_Melee_Attack_Punch_A", "Unarmed_Melee_Attack_Kick"],
		"ponta": 0.2, "base": 0.0, "repouso": "Unarmed_Idle"},
	"adaga": {"cena": A + "adaga.glb", "golpes": ["1H_Melee_Attack_Stab", "1H_Melee_Attack_Slice_Horizontal"],
		"ponta": 0.63, "base": 0.12, "repouso": "Idle"},
	"escudo": {"cena": A + "escudo.glb", "golpes": ["Block_Attack"], "mao": "e",
		"ponta": 0.4, "base": -0.4, "repouso": "Idle"},
	"besta": {"cena": A + "besta.glb", "golpes": ["2H_Ranged_Shoot"],
		"ponta": 0.0, "base": 0.0, "repouso": "2H_Ranged_Aiming", "projetil": "flecha"},
	"espada_larga": {"cena": A + "espada_larga.glb", "golpes": ["2H_Melee_Attack_Slice", "2H_Melee_Attack_Chop"],
		"ponta": 1.65, "base": 0.4, "guarda": "Blocking", "repouso": "2H_Melee_Idle"},
	"espada_osso": {"cena": A + "espada.glb", "golpes": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Chop"],
		"ponta": 1.2, "base": 0.3, "repouso": "Idle"},
	"machado": {"cena": A + "machado.glb", "golpes": ["1H_Melee_Attack_Chop", "1H_Melee_Attack_Slice_Diagonal"],
		"ponta": 0.8, "base": 0.4, "repouso": "Idle"},
	"machado_duplo": {"cena": A + "machado_duplo.glb", "golpes": ["2H_Melee_Attack_Chop", "2H_Melee_Attack_Slice"],
		"ponta": 1.1, "base": 0.6, "repouso": "2H_Melee_Idle"},
	"faca": {"cena": A + "machado.glb", "golpes": ["1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Chop"],
		"ponta": 0.8, "base": 0.4, "repouso": "Idle"},
	"escudo_torre": {"cena": A + "escudo_torre.glb", "golpes": ["Block_Attack"], "mao": "e",
		"ponta": 0.5, "base": -0.5, "repouso": "Idle"},
	"escudo_espinhos": {"cena": KIT + "armas/shield_spikes_color.gltf", "golpes": ["Block_Attack"], "mao": "e",
		"ponta": 0.45, "base": -0.45, "repouso": "Idle"},
	"besta_leve": {"cena": A + "besta_leve.glb", "golpes": ["1H_Ranged_Shoot"],
		"ponta": 0.0, "base": 0.0, "repouso": "1H_Ranged_Aiming", "projetil": "flecha"},
	"cajado": {"cena": A + "cajado.glb", "golpes": ["Spellcast_Shoot"],
		"ponta": 1.2, "base": 0.0, "repouso": "Idle", "projetil": "energia"},
	"marreta_pedra": {"cena": A + "martelo.glb", "golpes": ["2H_Melee_Attack_Slice", "2H_Melee_Attack_Chop"],
		"ponta": 1.3, "base": 0.7, "repouso": "2H_Melee_Idle"},
	"rifle": {"cena": A + "rifle.glb", "golpes": ["2H_Ranged_Shoot"],
		"ponta": 0.0, "base": 0.0, "repouso": "2H_Ranged_Aiming", "projetil": "raio", "som": "laser"},
	"feixe": {"cena": A + "feixe.glb", "golpes": ["2H_Ranged_Shoot"],
		"ponta": 0.0, "base": 0.0, "repouso": "2H_Ranged_Aiming", "feixe": Vector3(0, 0.09, 0.85), "som": "feixe"},
	"taco": {"cena": C + "taco.glb", "golpes": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Slice_Horizontal"], "ponta": 1.1, "base": 0.4, "guarda": "Blocking", "repouso": "Idle"},
	"facao": {"cena": C + "facao.glb", "golpes": ["1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Chop"], "ponta": 0.9, "base": 0.2, "repouso": "Idle"},
	"marreta": {"cena": C + "marreta.glb", "golpes": ["2H_Melee_Attack_Chop"], "ponta": 1.2, "base": 0.8, "guarda": "Blocking", "repouso": "2H_Melee_Idle"},
	"marreta_energia": {"cena": C + "marreta_energia.glb", "golpes": ["2H_Melee_Attack_Chop"], "ponta": 1.25, "base": 0.8, "guarda": "Blocking", "repouso": "2H_Melee_Idle"},
	"punhal_energia": {"cena": C + "punhal_energia.glb", "golpes": ["1H_Melee_Attack_Stab", "1H_Melee_Attack_Slice_Horizontal"], "ponta": 0.65, "base": 0.15, "repouso": "Idle"},
	"escudo_tatico": {"cena": C + "escudo_tatico.glb", "golpes": ["Block_Attack"], "mao": "e", "ponta": 0.45, "base": -0.45, "repouso": "Idle"},
	"escudo_energia": {"cena": C + "escudo_energia.glb", "golpes": ["Block_Attack"], "mao": "e", "ponta": 0.4, "base": -0.4, "repouso": "Idle"},
	"pistola": {"cena": C + "pistola.glb", "golpes": ["1H_Ranged_Shoot"], "ponta": 0.0, "base": 0.0, "repouso": "1H_Ranged_Aiming", "projetil": "bala", "som": "tiro"},
	"fuzil": {"cena": C + "fuzil.glb", "golpes": ["2H_Ranged_Shoot"], "ponta": 0.0, "base": 0.0, "repouso": "2H_Ranged_Aiming", "projetil": "bala", "som": "tiro"},
	"espingarda": {"cena": C + "espingarda.glb", "golpes": ["2H_Ranged_Shoot"], "ponta": 0.0, "base": 0.0, "repouso": "2H_Ranged_Aiming", "projetil": "bala", "som": "tiro"},
	"lamina_energia": {"cena": F + "lamina_energia.glb", "golpes": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Slice_Horizontal"],
		"ponta": 1.4, "base": 0.35, "guarda": "Blocking", "repouso": "Idle"},
}

const N := "res://assets/electus/natureza/"
const M := KIT + "masmorra/"
## módulo do catálogo -> peças [cena, posição, giro, escala]. A colisão vem do catálogo, não daqui.
const MODULOS := {
	"muro": [[M + "wall.gltf.glb"]],
	"muro_meio": [[M + "wall_half.gltf.glb"]],
	"muro_janela": [[M + "wall_archedwindow_open.gltf.glb"]],
	"muro_porta": [[M + "wall_doorway.glb"]],
	"muro_quebrado": [[M + "wall_broken.gltf.glb"]],
	"pilar": [[M + "pillar.gltf.glb"]],
	"coluna": [[M + "column.gltf.glb"]],
	"plataforma": [[M + "floor_foundation_allsides.gltf.glb"]],
	"terraco": [[M + "floor_foundation_allsides.gltf.glb", Vector3.ZERO, 0.0, Vector3(1.8182, 1, 1.8182)], [M + "floor_tile_large.gltf.glb", Vector3(0, 1.96, 0), 0.0, Vector3.ONE]],
	"escada": [[M + "stairs.gltf.glb", Vector3(0, 0, -2), 0.0, Vector3(0.8, 0.5, 1)]],
	"escada_alta": [[M + "stairs.gltf.glb", Vector3.ZERO, 0.0, Vector3(0.8, 0.5, 1)], [M + "stairs.gltf.glb", Vector3(0, 2, -4), 0.0, Vector3(0.8, 0.5, 1)],
		[M + "floor_foundation_allsides.gltf.glb", Vector3(0, 0, -2), 0.0, Vector3(1.8, 1, 1.8182)]],
	"piso": [[M + "floor_wood_large.gltf.glb", Vector3(0, -0.04, 0), 0.0, Vector3.ONE]],
	"barricada": [[M + "barrier.gltf.glb"]],
	"caixas": [[O + "caixote.glb", Vector3(-0.5, 0, 0.5), 4.0, Vector3.ONE * 0.68], [O + "caixote.glb", Vector3(0.48, 0, -0.42), 93.0, Vector3.ONE * 0.68],
		[O + "caixote.glb", Vector3(-0.05, 1.02, 0.05), 20.0, Vector3.ONE * 0.74]],
	"caixote": [[O + "caixote.glb"]],
	"barril": [[O + "barril.glb"]],
	"barris": [[O + "barril.glb", Vector3(-0.46, 0, 0), 0.0, Vector3(0.55, 0.45, 0.6)], [O + "barril.glb", Vector3(0.46, 0, 0), 70.0, Vector3(0.6, 0.45, 0.55)],
		[O + "barril.glb", Vector3(0, 0.88, 0), 140.0, Vector3(0.55, 0.44, 0.55)]],
	"entulho": [[M + "rubble_large.gltf.glb", Vector3.ZERO, 0.0, Vector3(0.86, 0.75, 0.75)]],
	"arvore_a": [[N + "arvore_a.glb"]],
	"arvore_b": [[N + "arvore_b.glb"]],
	"pinheiro": [[N + "pinheiro.glb"]],
	"pedra_a": [[O + "pedra_a.glb"]],
	"pedra_b": [[O + "pedra_b.glb"]],
	"pedra_c": [[O + "pedra_c.glb"]],
	"arbusto": [[N + "arbusto.glb"]],
	"tocha": [[M + "torch_lit.gltf.glb", Vector3(0, 1.2, 0), 0.0, Vector3.ONE * 1.6]],
	"telhado": [[K + "telhado.glb"]],
	"torre": [[K + "torre.glb"]],
	"obelisco": [[K + "obelisco.glb"]],
	"poco": [[K + "poco.glb"]],
	"tenda": [[K + "tenda.glb"]],
	"banca": [[K + "banca.glb"]],
	"carroca": [[K + "carroca.glb"]],
	"fogueira": [[K + "fogueira.glb"]],
	"cerca": [[K + "cerca.glb"]],
	"tronco": [[K + "tronco.glb"]],
	"lapide": [[K + "lapide.glb"]],
	"feno": [[K + "feno.glb"]],
	"trigo": [[K + "trigo.glb"]],
	"mesa": [[M + "table_long_decorated_A.gltf.glb"]],
	"cama": [[M + "bed_decorated.gltf.glb", Vector3(-0.55, 0, 0), 0.0, Vector3.ONE]],
	"bau": [[M + "chest_gold.glb"]],
	"tonel": [[M + "keg_decorated.gltf.glb"]],
	"caixotes": [[M + "crates_stacked.gltf.glb"]],
	"carga": [[M + "box_stacked.gltf.glb", Vector3.ZERO, 0.0, Vector3(0.96, 0.74, 0.94)]],
	"estandarte": [[M + "banner_patternB_red.gltf.glb", Vector3.ZERO, 0.0, Vector3.ONE * 0.9]],
}
const K := "res://assets/electus/campo/"
const E := KIT + "espaco/"
const FUTURISTA := {"tocha": "poste", "estandarte": "painel_holo"}   ## nomes diferentes; os demais têm o mesmo do módulo
## Módulos que no futurista usam a base espacial do KayKit, na medida da caixa do catálogo.
const FUTURISTA_PECAS := {
	"telhado": [[E + "roofmodule_solarpanels.gltf", Vector3(0, 0.55, 0), 0.0, Vector3(6.6, 5, 6.6)]],
	"torre": [[E + "structure_tall.gltf", Vector3.ZERO, 0.0, Vector3(2.27, 2, 2.27)], [O + "barreira.glb", Vector3(-1, 4, -1.85), 0.0, Vector3.ONE],
		[O + "barreira.glb", Vector3(1, 4, -1.85), 0.0, Vector3.ONE], [O + "barreira.glb", Vector3(-1.85, 4, 0), 90.0, Vector3.ONE], [O + "barreira.glb", Vector3(1.85, 4, 0), 90.0, Vector3.ONE]],
	"obelisco": [[E + "windturbine_tall.gltf", Vector3.ZERO, 0.0, Vector3.ONE * 1.55]],
	"poco": [[E + "drill_structure.gltf", Vector3.ZERO, 0.0, Vector3.ONE * 1.15]],
	"tenda": [[E + "basemodule_garage.gltf", Vector3.ZERO, 90.0, Vector3(1.5, 2.1, 1.7)]],
	"banca": [[E + "cargodepot_A.gltf", Vector3.ZERO, 0.0, Vector3(1.5, 2.3, 0.75)]],
	"carroca": [[E + "spacetruck.gltf", Vector3(0, 0.28, 0), 0.0, Vector3.ONE * 3.5]],
	"fogueira": [[E + "lights.gltf", Vector3.ZERO, 0.0, Vector3(1.7, 1.7, 1.7)]],
	"cerca": [[O + "barreira.glb", Vector3(-1, 0, 0), 0.0, Vector3.ONE], [O + "barreira.glb", Vector3(1, 0, 0), 180.0, Vector3.ONE]],
	"lapide": [[E + "solarpanel.gltf", Vector3.ZERO, 0.0, Vector3(1, 2.8, 1)]],
	"feno": [[E + "containers_B.gltf", Vector3.ZERO, 0.0, Vector3(2.9, 4, 2.9)], [E + "containers_A.gltf", Vector3(0, 0.78, 0), 45.0, Vector3(2.4, 3.6, 2.4)]],
	"mesa": [[E + "cargo_B_stacked.gltf", Vector3(0, 0, -1), 0.0, Vector3(2, 1, 1.9)], [E + "cargo_A_stacked.gltf", Vector3(0, 0, 1), 0.0, Vector3(2, 1, 1.9)]],
	"cama": [[E + "roofmodule_cargo_A.gltf", Vector3(0, 0.16, 0), 0.0, Vector3(1.85, 1.6, 2.1)]],
	"bau": [[E + "containers_D.gltf", Vector3.ZERO, 0.0, Vector3(3.3, 6, 2.8)]],
	"tonel": [[E + "tunnel_straight_A.gltf", Vector3(0, -0.6, 0), 0.0, Vector3(1.75, 3.1, 2.1)]],
	"caixotes": [[E + "cargo_A_stacked.gltf", Vector3.ZERO, 0.0, Vector3.ONE * 2.05]],
	"carga": [[E + "cargodepot_B.gltf", Vector3.ZERO, 0.0, Vector3(1.62, 2.35, 1.6)]],
}
const ITENS := {"pocao": I + "pocao.glb", "cristal": I + "cristal.glb", "kit_medico": I + "kit_medico.glb", "celula": I + "celula.glb"}


## Peças de um módulo na pele do tema. A colisão é a mesma em todas. No misto, cada quarteirão de 24 m sorteia a sua.
static func pecas(modulo: String, pele: String, onde: Vector2) -> Array:
	var nome := modulo.trim_prefix("module.")
	var base: Array = MODULOS.get(nome, [])
	if base.is_empty() or String(base[0][0]).begins_with(N) or nome in ["tronco", "trigo"] or nome.begins_with("pedra_") or pele_em(pele, onde) == "medieval":
		return base
	if pele == "contemporaneo":
		return [[C + {"tocha": "poste", "estandarte": "placa"}.get(nome, nome) + ".glb"]]
	if nome == "barricada":
		return [[O + "barreira.glb", Vector3(-1, 0, 0), 0.0, Vector3.ONE], [O + "barreira.glb", Vector3(1, 0, 0), 180.0, Vector3.ONE]]
	if FUTURISTA_PECAS.has(nome):
		return FUTURISTA_PECAS[nome]
	return [[F + FUTURISTA.get(nome, nome) + ".glb"]]


static func pele_em(pele: String, onde: Vector2) -> String:
	if pele != "misto":
		return pele
	return "futurista" if hash(Vector2i((onde / 24.0).floor())) % 2 == 0 else "medieval"


static func cena_do_item(reg: Dictionary) -> String:
	if reg.id.begins_with("weapon."):
		return modelo_da_arma(reg).cena
	return ITENS.get(reg.model, ITENS["pocao"])


static func cor_do_item(reg: Dictionary) -> Color:
	if reg.has("rarity"):
		return Color(Forja.raridade(reg.rarity).color)
	if reg.id.begins_with("weapon."):
		return Color(1.0, 0.72, 0.25) if reg.kind == "melee" else Color(0.75, 0.45, 1.0)
	return Color(1.0, 0.25, 0.3) if reg.effect == "heal" else Color(0.3, 0.6, 1.0)


## Cor escolhida no editor: tinge o metal e dá um brilho leve.
static func tingir(no: Node, arma: Dictionary) -> void:
	if not arma.has("color"):
		return
	var cor := Color(arma.color)
	for m in no.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as BaseMaterial3D
			if mat:
				mat = mat.duplicate()
				if mat.resource_name.begins_with("f_"):
					# Peças futuristas: só a parte luminosa muda de cor.
					if mat.resource_name != "f_luz":
						continue
					mat.albedo_color = cor
					mat.emission = cor
					m.set_surface_override_material(i, mat)
					continue
				if mat.resource_name.begins_with("r_"):
					# Peças com textura própria: tinge de leve e recolore só o que já brilha.
					mat.albedo_color = Color.WHITE.lerp(cor, 0.55)
					if mat.emission_enabled:
						mat.emission = cor
						mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
						m.set_surface_override_material(i, mat)
						continue
				mat.albedo_color = Color.WHITE.lerp(cor, 0.65)
				mat.emission_enabled = true
				mat.emission = cor
				mat.emission_energy_multiplier = 0.25
				m.set_surface_override_material(i, mat)


## Corpos para as listas, com os realistas primeiro. Os do kit antigo continuam por causa das criações salvas.
static func escolhas() -> Array:
	return PERSONAGENS.keys().map(func(k): return [String(k).replace("_", " ").capitalize() + ("" if k in REALISTAS else " (estilo antigo)"), k])


static func corpo(modelo: String) -> String:
	return INIMIGOS.get(modelo, PERSONAGENS.get(modelo, PERSONAGENS.cavaleiro))


## Personagem parado com a arma na mão, para menus e editores.
static func boneco(modelo: String, cores := {}, arma := {}, traje := []) -> Node3D:
	var b: Node3D = (load(corpo(modelo)) as PackedScene).instantiate()
	b.scale = Vector3.ONE * ESCALA_PERSONAGEM
	pintar(b, cores)
	ForjaVisual.vestir(b, traje)
	var info := modelo_da_arma(arma) if not arma.is_empty() else {}
	var osso := "handslot.l" if info.get("mao", "d") == "e" else "handslot.r"
	var mao: Node3D
	for n in b.find_children("*", "BoneAttachment3D", true, false):
		if String(n.bone_name).begins_with("handslot"):
			for m in n.get_children():
				m.visible = false
			if n.bone_name == osso:
				mao = n
	if mao == null:
		mao = BoneAttachment3D.new()
		b.find_children("*", "Skeleton3D", true, false)[0].add_child(mao)
		mao.bone_name = osso
	if info.get("cena", "") != "":
		var a := no_da_arma(arma)
		a.scale *= escala_da_arma(modelo, info)
		mao.add_child(a)
		var pg := pegada(arma, info)
		if pg.tipo != PoseArma.Tipo.NENHUM:
			var esq: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
			var pose_arma := PoseArma.new()
			esq.add_child(pose_arma)
			pose_arma.arma = a
			for k in pg:
				pose_arma.set(k, pg[k])
			if pg.tipo in [PoseArma.Tipo.LONGA, PoseArma.Tipo.CURTA]:
				PoseArma.alinhar(esq, a)
				info = info.merged({"repouso": "Idle"}, true)
	var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
	var pose: String = info.get("repouso", "Idle")
	ap.get_animation(pose).loop_mode = Animation.LOOP_LINEAR
	ap.play(pose)
	return b


## Pinta o personagem: `cloth` troca a cor do tecido e `metal` tinge o que é cinza. Pele e couro não mudam.
static func pintar(no: Node, cores: Dictionary) -> void:
	var feitos := {}
	for m in no.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count() if m.mesh else 0:
			var mat := m.mesh.surface_get_material(i) as BaseMaterial3D
			if mat == null or (cores.is_empty() and not mat.resource_name.begins_with("r_")):
				continue
			if not feitos.has(mat):
				feitos[mat] = _pintado(mat, cores)
			m.set_surface_override_material(i, feitos[mat])


static func _pintado(mat: BaseMaterial3D, cores: Dictionary) -> Material:
	if mat.resource_name.begins_with("f_"):
		var chave: String = {"f_laranja": "cloth", "f_branco": "metal", "f_medio": "metal"}.get(mat.resource_name, "")
		if not cores.has(chave):
			return mat
		var c: BaseMaterial3D = mat.duplicate()
		c.albedo_color = Color(cores[chave]).lerp(mat.albedo_color, 0.25)
		return c
	var s := ShaderMaterial.new()
	if mat.resource_name.begins_with("r_"):
		s.shader = preload("res://scripts/visual/pintura_real.gdshader")
		s.set_shader_parameter("relevo", mat.normal_texture)
		s.set_shader_parameter("orm", mat.metallic_texture)
		if mat.emission_enabled:
			s.set_shader_parameter("luz", mat.emission_texture)
			s.set_shader_parameter("forca_luz", mat.emission_energy_multiplier)
	else:
		s.shader = preload("res://scripts/visual/pintura.gdshader")
	s.set_shader_parameter("textura", mat.albedo_texture)
	s.set_shader_parameter("rugosidade", mat.roughness)
	for k in ["cloth", "metal"]:
		s.set_shader_parameter("usa_" + k, cores.has(k))
		s.set_shader_parameter(k, Color(cores.get(k, "#ffffff")))
	return s


## As peças novas já saem na medida de uma mão adulta; nas mãos grandes do kit, crescem na mesma proporção.
static func escala_da_arma(modelo: String, info: Dictionary) -> float:
	var nova := String(info.cena).begins_with(A)
	if modelo in REALISTAS:
		return 1.0 if nova else ESCALA_ARMA_REALISTA
	return 1.0 / ESCALA_ARMA_REALISTA if nova else 1.0


static func modelo_da_arma(arma: Dictionary) -> Dictionary:
	var chave: String = arma.get("model", String(arma.get("id", "")).trim_prefix("weapon."))
	var info: Dictionary = ARMAS.get(chave, ARMAS["espada"])
	if arma.has("build"):
		info = info.duplicate()
		info.erase("feixe")
		if arma.kind == "projectile" and arma.build.theme == "futurista" and info.ponta == 0.0:
			info.merge({"som": "laser", "projetil": "raio"}, true)
		if info.ponta > 0.0 and DisplayServer.get_name() != "headless":
			info.ponta = ForjaVisual.malha(arma.build).get_aabb().end.y
	return info


## Como as mãos seguram esta arma, para a PoseArma.
static func pegada(arma: Dictionary, info: Dictionary) -> Dictionary:
	if arma.is_empty() or info.get("cena", "") == "" or info.get("mao", "d") == "e":
		return {"tipo": PoseArma.Tipo.NENHUM}
	if info.ponta > 0.0:
		return {"tipo": PoseArma.Tipo.HASTE if String(info.repouso).begins_with("2H") else PoseArma.Tipo.CAJADO if info.get("projetil", "") == "energia" else PoseArma.Tipo.UMA}
	var familia: String = arma.get("build", {}).get("family", "")
	if familia == "pistola" or familia == "" and arma.get("model", "") in ["pistola", "besta_leve"]:
		return {"tipo": PoseArma.Tipo.CURTA, "apoio": Vector3(0.02, -0.07, 0.015), "pente": Vector3(0, -0.2, -0.04)}
	var partes: Dictionary = arma.get("build", {}).get("parts", {})
	var sob := 0.03 if familia == "besta" or familia == "" else 0.055
	var r := {"tipo": PoseArma.Tipo.LONGA, "apoio": Vector3(0, sob, 0.4), "pente": Vector3(0, -0.06, 0.25)}
	if String(partes.get("acess", "")).begins_with("empunhadura@"):
		r.apoio = Vector3(0, 0.0, 0.46)
	return r


## Modelo da arma pronto para pôr na mão, no chão ou numa vitrine.
static func no_da_arma(arma: Dictionary) -> Node3D:
	if arma.has("build"):
		return ForjaVisual.no(arma.build)
	var pronta := ForjaVisual.pronta(arma.get("model", ""))
	if not pronta.is_empty():
		var f := ForjaVisual.no(pronta)
		if arma.has("color"):
			ForjaVisual.recolorir(f, Color(arma.color), pronta.theme == "futurista")
		return f
	var info := modelo_da_arma(arma)
	if info.cena == "":
		return Node3D.new()
	var n: Node3D = (load(info.cena) as PackedScene).instantiate()
	tingir(n, arma)
	return n
