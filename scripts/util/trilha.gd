extends Node
## Autoload: música e ambiente conforme o estado da partida. As camadas do tema tocam juntas e sincronizadas;
## mudar de estado só muda o volume de cada uma, então a música nunca recomeça.

enum Estado { MENU, EXPLORAR, COMBATE, FINAL, RESULTADO }
const A := "res://assets/electus/audio/"
const MUDO := -60.0
## volume (dB) de cada camada: base, combate, final
const CAMADAS := {Estado.EXPLORAR: [-4.0, MUDO, MUDO], Estado.COMBATE: [-6.0, -5.0, MUDO], Estado.FINAL: [-9.0, -5.0, -6.0], Estado.RESULTADO: [-12.0, MUDO, MUDO]}

var estado := Estado.MENU
var _musica: AudioStreamPlayer
var _ambiente: AudioStreamPlayer
var _sinc: AudioStreamSynchronized
var _vol := [MUDO, MUDO, MUDO]
var _tocando := ""
var _relogio := 0.0
var _combate_ate := 0.0
var _agora := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_musica = AudioStreamPlayer.new()
	_musica.bus = "Musica"
	add_child(_musica)
	_ambiente = AudioStreamPlayer.new()
	_ambiente.bus = "Ambiente"
	add_child(_ambiente)


## Estado pela partida em curso. Função sem som, para poder ser testada.
static func avaliar(p: MatchController, em_luta: bool) -> Estado:
	if p == null or p.resolver == null or p.resolver.participantes.is_empty():
		return Estado.MENU
	if p.terminou:
		return Estado.RESULTADO
	var vivos := p.vivos().size()
	var acabando: bool = p.chefe() != null or (p.config.participantes > 4 and p.config.retorno == 0.0 and p.config.modo != "treino" and not p.tem_ondas() and vivos <= 3)
	if acabando:
		return Estado.FINAL
	return Estado.COMBATE if em_luta else Estado.EXPLORAR


func _process(delta: float) -> void:
	_agora += delta
	_relogio -= delta
	if _relogio <= 0.0:
		_relogio = 0.25
		_decidir()
	var alvo: Array = CAMADAS.get(estado, CAMADAS[Estado.EXPLORAR])
	if _sinc:
		for i in 3:
			_vol[i] = move_toward(_vol[i], alvo[i], delta * (28.0 if alvo[i] > _vol[i] else 14.0))
			_sinc.set_sync_stream_volume(i, _vol[i])


func _decidir() -> void:
	var cena := get_tree().current_scene
	var p: MatchController = cena.get("partida") if cena and cena.get("partida") is MatchController else null
	if p and not p.terminou:
		if not p.resolver.impacto.is_connected(_ao_impactar):
			p.resolver.impacto.connect(_ao_impactar.bind(p))
	estado = avaliar(p, _agora < _combate_ate)
	if estado == Estado.MENU or p == null:
		_por_musica("menu", "musica_menu")
		_por_ambiente("ambiente_medieval")
		return
	var pele := "futurista" if p.tema.pele == "futurista" else "medieval"
	var luta := estado in [Estado.COMBATE, Estado.FINAL] and not AudioProprio.para("musica_combate").is_empty()
	_por_musica(pele, "musica_combate" if luta else "musica_partida")
	_por_ambiente("ambiente_" + pele)
	Sons.piso = "passo_metal" if pele == "futurista" else "passo"


func _ao_impactar(a: Combatente, b: Combatente, _d: int, _g: bool, p: MatchController) -> void:
	var foco := p.em_foco()
	if foco and (a == foco or b == foco):
		_combate_ate = _agora + 7.0


func _por_musica(nome: String, gatilho: String) -> void:
	var meu := AudioProprio.para(gatilho)
	var chave := nome if meu.is_empty() else gatilho + str(meu.fluxo.get_instance_id())
	_musica.volume_db = linear_to_db(maxf(meu.volume, 0.001)) if not meu.is_empty() else 0.0
	if chave == _tocando:
		return
	_tocando = chave
	_sinc = null
	if not meu.is_empty():
		_musica.stream = meu.fluxo
	elif nome == "menu":
		_musica.stream = _laco("menu")
	else:
		_sinc = AudioStreamSynchronized.new()
		_sinc.stream_count = 3
		_vol = [MUDO, MUDO, MUDO]
		for i in 3:
			_sinc.set_sync_stream(i, _laco("%s_%s" % [nome, ["base", "combate", "final"][i]]))
			_sinc.set_sync_stream_volume(i, MUDO)
		_musica.stream = _sinc
	_musica.play()


func _por_ambiente(nome: String) -> void:
	if _ambiente.has_meta("nome") and _ambiente.get_meta("nome") == nome:
		return
	_ambiente.set_meta("nome", nome)
	_ambiente.stream = _laco(nome)
	_ambiente.volume_db = -10.0
	_ambiente.play()


static func _laco(nome: String) -> AudioStream:
	var s: AudioStreamOggVorbis = load(A + nome + ".ogg")
	s.loop = true
	return s
