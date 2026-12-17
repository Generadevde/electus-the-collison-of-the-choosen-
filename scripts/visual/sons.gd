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
	"feixe": {"d": 0.34, "ruido": [0.25, -1.0, 0.7], "tons": [[180, 0.4, 4.0], [363, 0.3, 5.0], [910, 0.12, 6.0]], "varre": 0.25},
	"disparo": {"d": 0.25, "ruido": [0.6, 30.0, 0.6], "tons": [[210, 0.6, 22.0], [330, 0.3, 30.0]], "varre": -0.6},
	"apanhar": {"d": 0.22, "ruido": [0.1, 50.0, 0.5], "tons": [[620, 0.3, 14.0], [930, 0.25, 12.0]], "varre": 0.35},
	"usar": {"d": 0.5, "ruido": [0.12, -1.0, 0.3], "tons": [[300, 0.12, 4.0]], "varre": 0.6},
	"cura": {"d": 0.7, "ruido": [0.0, 10.0, 0.5], "tons": [[523, 0.28, 5.0], [659, 0.24, 4.5], [784, 0.22, 4.0]], "varre": 0.0},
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


## Som posicional no nó; some ao terminar.
static func tocar(no: Node3D, nome: String, volume_db := 0.0) -> void:
	if DisplayServer.get_name() == "headless" or not no.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = fluxo(nome)
	p.volume_db = volume_db
	p.pitch_scale = randf_range(0.93, 1.07)
	p.unit_size = 8.0
	p.max_distance = 60.0
	no.add_child(p)
	p.position.y = 1.2
	p.finished.connect(p.queue_free)
	p.play()
