extends Node
## Autoload: opções do jogador em user://config.cfg.

signal mudou

const ARQUIVO := "user://config.cfg"
var valores := {"minimapa": true, "minimapa_zoom": 60.0, "sensibilidade": 1.0, "tela_cheia": false, "vsync": true, "volume": 0.8, "vol_musica": 0.6, "vol_ambiente": 0.6, "vol_combate": 1.0, "vol_interface": 0.8, "cinema": true, "magias": [], "primeira_pessoa": false, "camera_dist": 3.6, "teclas": {}}


const CANAIS := {"Musica": "vol_musica", "Ambiente": "vol_ambiente", "Combate": "vol_combate", "Interface": "vol_interface"}


func _ready() -> void:
	for c in CANAIS:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, c)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var c := ConfigFile.new()
	if c.load(ARQUIVO) == OK:
		for k in valores:
			valores[k] = c.get_value("opcoes", k, valores[k])
	_aplicar()


func obter(k: String) -> Variant:
	return valores[k]


func definir(k: String, v: Variant) -> void:
	valores[k] = v
	var c := ConfigFile.new()
	for x in valores:
		c.set_value("opcoes", x, valores[x])
	c.save(ARQUIVO)
	_aplicar()
	mudou.emit()


func _aplicar() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(valores.volume, 0.0001)))
	for c in CANAIS:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(c), linear_to_db(maxf(valores[CANAIS[c]], 0.0001)))
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if valores.vsync else DisplayServer.VSYNC_DISABLED)
	var modo := DisplayServer.window_get_mode()
	if valores.tela_cheia and modo != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not valores.tela_cheia and modo == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
