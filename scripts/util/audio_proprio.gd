class_name AudioProprio
extends RefCounted
## Sons e músicas importados pelo jogador: cópia em user://audio e lista em audio.json.

const LIMITE := 20 * 1024 * 1024
const GATILHOS := [["Nenhum momento", ""], ["Música do menu", "musica_menu"], ["Música da partida", "musica_partida"], ["Música de combate", "musica_combate"],
	["Golpe que acerta", "impacto"], ["Golpe bloqueado", "bloqueio"], ["Balanço da arma", "sopro"], ["Balanço pesado", "sopro_pesado"], ["Disparo", "disparo"],
	["Apanhar item", "apanhar"], ["Cura e escudo", "cura"], ["Eliminação", "eliminacao"], ["Vitória", "vitoria"], ["Derrota", "derrota"], ["Botões", "clique"]]

static var pasta := "user://audio"
static var _lista := []
static var _de := ""
static var _fluxos := {}


static func lista() -> Array:
	if _de != pasta:
		_de = pasta
		_fluxos.clear()
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(pasta + "/audio.json")) if FileAccess.file_exists(pasta + "/audio.json") else []
		_lista = (j if j is Array else []).filter(func(r): return r is Dictionary and r.has_all(["id", "nome", "arquivo", "volume", "repetir", "gatilho", "origem"]) and String(r.arquivo).is_valid_filename())
	return _lista


static func _gravar() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	var f := FileAccess.open(pasta + "/audio.json.tmp", FileAccess.WRITE)
	if f and f.store_string(JSON.stringify(_lista, " ")):
		f.close()
		DirAccess.rename_absolute(pasta + "/audio.json.tmp", pasta + "/audio.json")


static func _ler(c: String) -> AudioStream:
	var s: AudioStream
	match c.get_extension().to_lower():
		"ogg": s = AudioStreamOggVorbis.load_from_file(c)
		"mp3": s = AudioStreamMP3.load_from_file(c)
		"wav": s = AudioStreamWAV.load_from_file(c)
	return s if s and s.get_length() > 0.0 else null


## Copia e registra. Devolve "" ou o motivo da recusa.
static func importar(origem: String) -> String:
	if not origem.get_extension().to_lower() in ["ogg", "mp3", "wav"]:
		return "Use um arquivo OGG, MP3 ou WAV."
	var f := FileAccess.open(origem, FileAccess.READ)
	if f == null:
		return "Não foi possível abrir o arquivo."
	if f.get_length() > LIMITE:
		return "O arquivo passa de 20 MB."
	f.close()
	if _ler(origem) == null:
		return "O arquivo não é um áudio que o jogo consiga tocar."
	lista()
	DirAccess.make_dir_recursive_absolute(pasta)
	var id := "som_%d_%04d" % [int(Time.get_unix_time_from_system()), randi() % 10000]
	var nome := id + "." + origem.get_extension().to_lower()
	if DirAccess.copy_absolute(origem, pasta + "/" + nome) != OK:
		return "Não foi possível copiar o arquivo."
	_lista.append({"id": id, "nome": origem.get_file().get_basename().left(40), "arquivo": nome, "volume": 1.0, "repetir": false, "gatilho": "", "origem": ""})
	_gravar()
	return ""


static func _por_id(id: String) -> Dictionary:
	for r in lista():
		if r.id == id:
			return r
	return {}


## Um momento tem no máximo um arquivo: escolher de novo tira do anterior.
static func mudar(id: String, campo: String, v: Variant) -> void:
	if campo == "gatilho" and v != "":
		for r in lista():
			if r.gatilho == v:
				r.gatilho = ""
	_por_id(id)[campo] = v
	_gravar()


static func apagar(id: String) -> void:
	var r := _por_id(id)
	if r.is_empty():
		return
	DirAccess.remove_absolute(pasta + "/" + r.arquivo)
	_fluxos.erase(id)
	_lista.erase(r)
	_gravar()


## {fluxo, volume} do arquivo, ou {} se não dá para tocar.
static func abrir(id: String) -> Dictionary:
	var r := _por_id(id)
	if r.is_empty():
		return {}
	if not _fluxos.has(id):
		_fluxos[id] = _ler(pasta + "/" + r.arquivo)
	var s: AudioStream = _fluxos[id]
	if s == null:
		return {}
	var laco: bool = r.repetir or String(r.gatilho).begins_with("musica")
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD if laco else AudioStreamWAV.LOOP_DISABLED
		s.loop_end = int(s.get_length() * s.mix_rate)
	else:
		s.loop = laco
	return {"fluxo": s, "volume": float(r.volume)}


static func para(gatilho: String) -> Dictionary:
	for r in lista():
		if r.gatilho == gatilho:
			return abrir(r.id)
	return {}
