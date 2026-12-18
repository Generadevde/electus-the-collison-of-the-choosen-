class_name Sons
extends RefCounted
## Sons curtos sintetizados por código (nenhum arquivo externo), em cache.

const TAXA := 22050
static var _cache := {}


## Cada receita: duração, ruído [volume, queda, filtro 0..1], tons [[hz, volume, queda], ...], varredura de tom.
const RECEITAS := {
	"impacto": {"d": 0.28, "ruido": [0.9, 26.0, 0.35], "tons": [[95, 0.9, 16.0], [180, 0.3, 24.0]], "varre": -0.5},
	"bloqueio": {"d": 0.55, "ruido": [0.5, 60.0, 0.9], "tons": [[740, 0.35, 9.0], [1187, 0.3, 11.0], [1893, 0.22, 14.0], [2741, 0.14, 18.0]], "varre": 0.0},
	"sopro": {"d": 0.2, "ruido": [0.5, -1.0, 0.45], "tons": [], "varre": 0.0},
	"sopro_pesado": {"d": 0.32, "ruido": [0.75, -1.0, 0.2], "tons": [], "varre": 0.0},
	"esquiva": {"d": 0.22, "ruido": [0.35, -1.0, 0.25], "tons": [], "varre": 0.0},
	"guarda": {"d": 0.12, "ruido": [0.3, 45.0, 0.6], "tons": [[420, 0.15, 35.0]], "varre": 0.0},
	"queda": {"d": 0.5, "ruido": [0.6, 14.0, 0.15], "tons": [[62, 0.9, 9.0]], "varre": -0.4},
	"laser": {"d": 0.22, "ruido": [0.12, 40.0, 0.8], "tons": [[1250, 0.45, 14.0], [1880, 0.2, 20.0]], "varre": -1.6},
	"tiro": {"d": 0.3, "ruido": [0.9, 26.0, 0.55], "tons": [[170, 0.6, 22.0], [85, 0.5, 14.0]], "varre": -0.8},
	"feixe": {"d": 0.34, "ruido": [0.25, -1.0, 0.7], "tons": [[180, 0.4, 4.0], [363, 0.3, 5.0], [910, 0.12, 6.0]], "varre": 0.25},
	"disparo": {"d": 0.25, "ruido": [0.6, 30.0, 0.6], "tons": [[210, 0.6, 22.0], [330, 0.3, 30.0]], "varre": -0.6},
	"apanhar": {"d": 0.22, "ruido": [0.1, 50.0, 0.5], "tons": [[620, 0.3, 14.0], [930, 0.25, 12.0]], "varre": 0.35},
	"usar": {"d": 0.5, "ruido": [0.12, -1.0, 0.3], "tons": [[300, 0.12, 4.0]], "varre": 0.6},
	"cura": {"d": 0.7, "ruido": [0.0, 10.0, 0.5], "tons": [[523, 0.28, 5.0], [659, 0.24, 4.5], [784, 0.22, 4.0]], "varre": 0.0},
	"estrondo": {"d": 1.1, "ruido": [0.9, 5.5, 0.12], "tons": [[44, 1.0, 4.5], [67, 0.5, 7.0]], "varre": -0.35},
	"surgir": {"d": 0.8, "ruido": [0.35, -1.0, 0.18], "tons": [[110, 0.3, 3.0], [165, 0.2, 3.5]], "varre": 0.5},
	"onda": {"d": 1.3, "ruido": [0.05, 4.0, 0.2], "tons": [[147, 0.5, 2.4], [220, 0.35, 2.8], [294, 0.2, 3.4]], "varre": 0.0},
	"clique": {"d": 0.05, "ruido": [0.15, 90.0, 0.8], "tons": [[880, 0.25, 70.0]], "varre": 0.0},
	"alerta": {"d": 0.6, "ruido": [0.0, 10.0, 0.5], "tons": [[440, 0.3, 5.0], [466, 0.25, 5.0]], "varre": 0.0},
	"eliminacao": {"d": 0.5, "ruido": [0.1, 30.0, 0.4], "tons": [[392, 0.3, 7.0], [587, 0.3, 6.0]], "varre": 0.0},
	"quebra": {"d": 0.5, "ruido": [1.0, 12.0, 0.5], "tons": [[130, 0.6, 18.0], [410, 0.35, 30.0], [690, 0.2, 36.0]], "varre": -0.4},
	"quebra_metal": {"d": 0.6, "ruido": [0.7, 16.0, 0.8], "tons": [[240, 0.5, 11.0], [617, 0.35, 13.0], [1130, 0.25, 17.0]], "varre": -0.15},
	"mg_fogo": {"d": 0.9, "ruido": [0.95, 4.5, 0.22], "tons": [[58, 0.7, 6.0], [92, 0.35, 8.0]], "varre": -0.3},
	"mg_gelo": {"d": 0.9, "ruido": [0.35, 14.0, 0.95], "tons": [[1480, 0.3, 6.0], [2217, 0.24, 7.0], [2960, 0.18, 8.0], [3951, 0.1, 10.0]], "varre": 0.06},
	"mg_raio": {"d": 0.6, "ruido": [1.0, 9.0, 0.9], "tons": [[70, 0.8, 7.0], [1900, 0.22, 22.0]], "varre": -0.9},
	"mg_natureza": {"d": 0.8, "ruido": [0.55, -1.0, 0.5], "tons": [[196, 0.25, 4.0], [294, 0.2, 4.5], [392, 0.14, 5.0]], "varre": 0.18},
	"mg_vento": {"d": 0.9, "ruido": [0.9, -1.0, 0.55], "tons": [[330, 0.06, 2.0]], "varre": 0.4},
	"mg_terra": {"d": 1.0, "ruido": [1.0, 7.0, 0.1], "tons": [[41, 1.0, 5.0], [73, 0.6, 8.0]], "varre": -0.2},
	"mg_luz": {"d": 1.0, "ruido": [0.08, 6.0, 0.9], "tons": [[523, 0.26, 3.5], [784, 0.24, 4.0], [1047, 0.2, 4.5], [1568, 0.12, 6.0]], "varre": 0.08},
	"mg_sombra": {"d": 1.1, "ruido": [0.6, -1.0, 0.12], "tons": [[98, 0.45, 2.6], [104, 0.4, 2.8], [147, 0.2, 3.5]], "varre": -0.45},
	"passo_metal": {"d": 0.12, "ruido": [0.25, 55.0, 0.5], "tons": [[310, 0.2, 40.0], [505, 0.12, 45.0]], "varre": 0.0},
	"tiro_pistola": {"d": 0.22, "ruido": [0.85, 34.0, 0.7], "tons": [[240, 0.5, 30.0], [120, 0.35, 20.0]], "varre": -0.8},
	"tiro_fuzil": {"d": 0.26, "ruido": [0.95, 30.0, 0.6], "tons": [[190, 0.6, 26.0], [95, 0.5, 16.0], [1400, 0.08, 40.0]], "varre": -0.9},
	"tiro_espingarda": {"d": 0.5, "ruido": [1.0, 13.0, 0.4], "tons": [[110, 0.8, 12.0], [62, 0.7, 8.0]], "varre": -0.6},
	"tiro_besta": {"d": 0.3, "ruido": [0.3, 40.0, 0.5], "tons": [[196, 0.55, 14.0], [392, 0.25, 18.0], [95, 0.3, 22.0]], "varre": -0.25},
	"pente_sai": {"d": 0.14, "ruido": [0.45, 55.0, 0.75], "tons": [[1350, 0.2, 60.0], [420, 0.25, 45.0]], "varre": -0.3},
	"pente_entra": {"d": 0.2, "ruido": [0.55, 42.0, 0.8], "tons": [[980, 0.25, 40.0], [310, 0.4, 30.0], [2100, 0.12, 55.0]], "varre": 0.25},
	"celula": {"d": 0.4, "ruido": [0.1, 20.0, 0.9], "tons": [[440, 0.3, 9.0], [880, 0.25, 8.0], [1320, 0.15, 10.0]], "varre": 0.7},
	"modo": {"d": 0.09, "ruido": [0.3, 80.0, 0.85], "tons": [[1600, 0.2, 70.0], [640, 0.2, 60.0]], "varre": 0.0},
	"sacar": {"d": 0.18, "ruido": [0.4, 30.0, 0.5], "tons": [[520, 0.12, 30.0]], "varre": 0.5},
	"sacar_lamina": {"d": 0.35, "ruido": [0.3, 14.0, 0.95], "tons": [[1850, 0.16, 9.0], [2770, 0.12, 10.0]], "varre": 0.35},
	"ativa": {"d": 0.7, "ruido": [0.3, 8.0, 0.4], "tons": [[220, 0.4, 5.0], [330, 0.35, 5.0], [660, 0.2, 6.0]], "varre": 0.5},
	"passo": {"d": 0.09, "ruido": [0.4, 60.0, 0.2], "tons": [[85, 0.3, 50.0]], "varre": 0.0},
}


static func fluxo(nome: String) -> AudioStreamWAV:
	if _cache.has(nome):
		return _cache[nome]
	var r: Dictionary = RECEITAS[nome]
	var n := int(r.d * TAXA)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nome)
	var filtrado := 0.0
	for i in n:
		var t := float(i) / TAXA
		var u := float(i) / n
		filtrado += (rng.randf_range(-1, 1) - filtrado) * r.ruido[2]
		var env: float = sin(PI * u) ** 2 if r.ruido[1] < 0 else exp(-t * r.ruido[1])
		var s: float = filtrado * r.ruido[0] * env
		for tom in r.tons:
			s += sin(TAU * tom[0] * t * (1.0 + r.varre * u)) * tom[1] * exp(-t * tom[2])
		s *= minf(1.0, (1.0 - u) * 20.0)
		bytes.encode_s16(i * 2, int(clampf(tanh(s * 1.2), -1, 1) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = TAXA
	w.data = bytes
	_cache[nome] = w
	return w


const MAX_VOZES := 28         ## acima disto só tocam os sons importantes
const COMUNS := ["passo", "passo_metal", "sopro", "esquiva", "guarda", "usar"]
static var piso := "passo"    ## som de passo do chão da arena
static var _vozes := 0


static func _tela() -> bool:
	return DisplayServer.get_name() != "headless"


## Som posicional no nó; some ao terminar. O arquivo do jogador, se houver um para este som, vale no lugar.
static func tocar(no: Node3D, nome: String, volume_db := 0.0) -> void:
	if not _tela() or not no.is_inside_tree():
		return
	if nome == "passo":
		nome = piso
	if _vozes >= MAX_VOZES and nome in COMUNS:
		return
	var meu := AudioProprio.para(nome)
	var p := AudioStreamPlayer3D.new()
	p.stream = fluxo(nome) if meu.is_empty() else meu.fluxo
	p.volume_db = volume_db + (0.0 if meu.is_empty() else linear_to_db(maxf(meu.volume, 0.001)))
	p.bus = "Combate"
	p.pitch_scale = randf_range(0.93, 1.07)
	p.unit_size = 8.0
	p.max_distance = 60.0
	no.add_child(p)
	p.position.y = 1.2
	_vozes += 1
	p.tree_exiting.connect(func(): _vozes -= 1)
	p.finished.connect(p.queue_free)
	p.play()


## Som sem posição: botões, avisos, vitória e derrota.
static func interface(nome: String, volume_db := 0.0) -> void:
	if not _tela():
		return
	var arvore := Engine.get_main_loop() as SceneTree
	var meu := AudioProprio.para(nome)
	var p := AudioStreamPlayer.new()
	p.stream = meu.fluxo if not meu.is_empty() else load("res://assets/electus/audio/%s.ogg" % nome) if nome in ["vitoria", "derrota"] else fluxo(nome)
	p.volume_db = volume_db + (0.0 if meu.is_empty() else linear_to_db(maxf(meu.volume, 0.001)))
	p.bus = "Interface"
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	arvore.root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
