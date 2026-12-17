class_name Aparencia
extends RefCounted
## Liga IDs do catálogo a modelos e animações. Só apresentação: nenhum número de equilíbrio aqui.

const KIT := "res://assets/kaykit/"
const F := "res://assets/electus/futurista/"
## Corpos só de adversários: não aparecem nas escolhas do jogador.
const INIMIGOS := {"guardiao": "res://assets/electus/guardiao/guardiao.glb"}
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
	"androide": F + "androide.glb",
	"sentinela": F + "sentinela.glb",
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
	"Unarmed_Melee_Attack_Punch_A": [0.40, 0.55, 1.2],
	"Unarmed_Melee_Attack_Kick": [0.30, 0.45, 0.93],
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
	"punhos": {"cena": "", "golpes": ["Unarmed_Melee_Attack_Punch_A", "Unarmed_Melee_Attack_Kick"],
		"ponta": 0.2, "base": 0.0, "repouso": "Unarmed_Idle"},
	"adaga": {"cena": KIT + "armas/dagger.gltf", "golpes": ["1H_Melee_Attack_Stab", "1H_Melee_Attack_Slice_Horizontal"],
		"ponta": 0.95, "base": 0.2, "repouso": "Idle"},
	"escudo": {"cena": KIT + "armas/shield_round_color.gltf", "golpes": ["Block_Attack"], "mao": "e",
		"ponta": 0.4, "base": -0.4, "repouso": "Idle"},
	"besta": {"cena": KIT + "armas/crossbow_2handed.gltf", "golpes": ["2H_Ranged_Shoot"],
		"ponta": 0.0, "base": 0.0, "repouso": "2H_Ranged_Aiming", "projetil": "flecha"},
	"espada_larga": {"cena": KIT + "armas/sword_2handed_color.gltf", "golpes": ["2H_Melee_Attack_Slice", "2H_Melee_Attack_Chop"],
		"ponta": 1.9, "base": 0.5, "guarda": "Blocking", "repouso": "2H_Melee_Idle"},
	"espada_osso": {"cena": KIT + "armas_esqueleto/Skeleton_Blade.gltf", "golpes": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Chop"],
		"ponta": 1.1, "base": 0.3, "repouso": "Idle"},
	"machado": {"cena": KIT + "armas/axe_1handed.gltf", "golpes": ["1H_Melee_Attack_Chop", "1H_Melee_Attack_Slice_Diagonal"],
		"ponta": 0.95, "base": 0.4, "repouso": "Idle"},
	"machado_duplo": {"cena": KIT + "armas/axe_2handed.gltf", "golpes": ["2H_Melee_Attack_Chop", "2H_Melee_Attack_Slice"],
		"ponta": 1.25, "base": 0.6, "repouso": "2H_Melee_Idle"},
	"faca": {"cena": KIT + "armas_esqueleto/Skeleton_Axe.gltf", "golpes": ["1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Chop"],
		"ponta": 0.95, "base": 0.4, "repouso": "Idle"},
	"escudo_torre": {"cena": KIT + "armas/shield_square_color.gltf", "golpes": ["Block_Attack"], "mao": "e",
		"ponta": 0.5, "base": -0.5, "repouso": "Idle"},
	"escudo_espinhos": {"cena": KIT + "armas/shield_spikes_color.gltf", "golpes": ["Block_Attack"], "mao": "e",
		"ponta": 0.45, "base": -0.45, "repouso": "Idle"},
	"besta_leve": {"cena": KIT + "armas/crossbow_1handed.gltf", "golpes": ["1H_Ranged_Shoot"],
		"ponta": 0.0, "base": 0.0, "repouso": "1H_Ranged_Aiming", "projetil": "flecha"},
	"cajado": {"cena": KIT + "armas/staff.gltf", "golpes": ["Spellcast_Shoot"],
		"ponta": 1.2, "base": 0.0, "repouso": "Idle", "projetil": "energia"},
	"marreta_pedra": {"cena": "res://assets/electus/guardiao/marreta_pedra.glb", "golpes": ["2H_Melee_Attack_Slice", "2H_Melee_Attack_Chop"],
		"ponta": 1.7, "base": 0.9, "repouso": "2H_Melee_Idle"},
	"rifle": {"cena": F + "rifle.glb", "golpes": ["2H_Ranged_Shoot"],
		"ponta": 0.0, "base": 0.0, "repouso": "2H_Ranged_Aiming", "projetil": "raio", "som": "laser"},
	"feixe": {"cena": F + "feixe.glb", "golpes": ["2H_Ranged_Shoot"],
		"ponta": 0.0, "base": 0.0, "repouso": "2H_Ranged_Aiming", "feixe": Vector3(0, 0.1, 1.0), "som": "feixe"},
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
	"barricada": [[M + "barrier.gltf.glb"]],
	"caixas": [[M + "crates_stacked.gltf.glb"]],
	"caixote": [[M + "box_large.gltf.glb"]],
	"barril": [[M + "barrel_large.gltf.glb"]],
	"barris": [[M + "barrel_small_stack.gltf.glb"]],
	"entulho": [[M + "rubble_large.gltf.glb", Vector3.ZERO, 0.0, Vector3(0.86, 0.75, 0.75)]],
	"arvore_a": [[N + "arvore_a.glb"]],
	"arvore_b": [[N + "arvore_b.glb"]],
	"pinheiro": [[N + "pinheiro.glb"]],
	"pedra_a": [[N + "pedra_a.glb"]],
	"pedra_b": [[N + "pedra_b.glb"]],
	"pedra_c": [[N + "pedra_c.glb"]],
	"arbusto": [[N + "arbusto.glb"]],
	"tocha": [[M + "torch_lit.gltf.glb", Vector3(0, 1.2, 0), 0.0, Vector3.ONE * 1.6]],
	"estandarte": [[M + "banner_patternB_red.gltf.glb", Vector3.ZERO, 0.0, Vector3.ONE * 0.9]],
}
const FUTURISTA := {"tocha": "poste", "estandarte": "painel_holo"}   ## nomes diferentes; os demais têm o mesmo do módulo
const ITENS := {"pocao": N + "pocao.glb", "cristal": N + "cristal_protecao.glb", "kit_medico": F + "kit_medico.glb", "celula": F + "celula.glb"}


## Peças de um módulo na pele do tema. A colisão é a mesma em todas. No misto, cada quarteirão de 24 m sorteia a sua.
static func pecas(modulo: String, pele: String, onde: Vector2) -> Array:
	var nome := modulo.trim_prefix("module.")
	var base: Array = MODULOS.get(nome, [])
	if base.is_empty() or String(base[0][0]).begins_with(N) or pele_em(pele, onde) == "medieval":
		return base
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
				mat.albedo_color = Color.WHITE.lerp(cor, 0.65)
				mat.emission_enabled = true
				mat.emission = cor
				mat.emission_energy_multiplier = 0.25
				m.set_surface_override_material(i, mat)


static func corpo(modelo: String) -> String:
	return INIMIGOS.get(modelo, PERSONAGENS.get(modelo, PERSONAGENS.cavaleiro))


## Personagem parado com a arma na mão, para menus e editores.
static func boneco(modelo: String, cores := {}, arma := {}) -> Node3D:
	var b: Node3D = (load(corpo(modelo)) as PackedScene).instantiate()
	b.scale = Vector3.ONE * ESCALA_PERSONAGEM
	pintar(b, cores)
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
		var a: Node3D = (load(info.cena) as PackedScene).instantiate()
		tingir(a, arma)
		mao.add_child(a)
	var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
	var pose: String = info.get("repouso", "Idle")
	ap.get_animation(pose).loop_mode = Animation.LOOP_LINEAR
	ap.play(pose)
	return b


## Pinta o personagem: `cloth` troca a cor do tecido e `metal` tinge o que é cinza. Pele e couro não mudam.
static func pintar(no: Node, cores: Dictionary) -> void:
	if cores.is_empty():
		return
	var feitos := {}
	for m in no.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count() if m.mesh else 0:
			var mat := m.mesh.surface_get_material(i) as BaseMaterial3D
			if mat == null:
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
	s.shader = preload("res://scripts/visual/pintura.gdshader")
	s.set_shader_parameter("textura", mat.albedo_texture)
	s.set_shader_parameter("rugosidade", mat.roughness)
	for k in ["cloth", "metal"]:
		s.set_shader_parameter("usa_" + k, cores.has(k))
		s.set_shader_parameter(k, Color(cores.get(k, "#ffffff")))
	return s


static func modelo_da_arma(arma: Dictionary) -> Dictionary:
	var chave: String = arma.get("model", String(arma.get("id", "")).trim_prefix("weapon."))
	return ARMAS.get(chave, ARMAS["espada"])
