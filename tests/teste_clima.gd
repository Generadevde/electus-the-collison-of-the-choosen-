extends "res://tests/base_teste.gd"
## Clima: valores, ajustes, ciclo, efeito na percepção e conversão de arquivos antigos.


func test_preset_mapa_e_ajuste() -> void:
	var mapa := {"weather": {"base": "weather.chuva", "fog": 0.9}}
	var v := Clima.resolver(catalogo(), mapa)
	igual([v.fog, v.rain], [0.9, catalogo().item("weather.chuva").rain], "ajuste do mapa por cima do preset")
	igual(Clima.resolver(catalogo(), mapa, {"base": "weather.limpo"}).rain, 0.0, "escolha do jogador vence o mapa")
	certo(not Clima.resolver(catalogo(), {}).is_empty(), "mapa sem clima usa o primeiro")


func _arena(base: String) -> Arena:
	var a := Arena.new()
	arvore.root.add_child(a)
	a.montar(catalogo().mapa("map.patio"), null, {"base": base})
	return a


func test_nevoa_encurta_a_visao() -> void:
	var a := _arena("weather.limpo")
	perto(a.clima.visao(), 1.0, 0.001, "céu limpo não atrapalha")
	a.clima.definir(Clima.resolver(catalogo(), {}, {"base": "weather.nevoa"}), true)
	var c: Dictionary = catalogo().dados.combat
	perto(a.clima.visao(), 1.0 - catalogo().item("weather.nevoa").fog * c.sight_loss_fog, 0.001, "névoa encurta")
	a.free()


func test_dinamico_passa_de_um_para_outro() -> void:
	var a := _arena("weather.dinamico")
	a.clima._ciclo_s = 0.1
	a.clima._ciclo = ["weather.limpo", "weather.tempestade"]
	for i in 8:
		a.clima._physics_process(0.02)
	certo(a.clima._alvo.rain == 1.0, "o próximo clima entrou")
	a.clima._ciclo = []
	for i in 80:
		a.clima._physics_process(0.2)
	perto(a.clima.atual.rain, 1.0, 0.001, "chegou aos poucos")
	a.free()


func test_arquivo_da_versao_10_abre() -> void:
	var d: Dictionary = catalogo().dados.duplicate(true)
	d.schema_version = 10
	d.erase("weathers")
	for k in ["melee_height_m", "pickup_height_m", "sight_loss_fog", "sight_loss_rain", "sight_loss_night"]:
		d.combat.erase(k)
	for m in d.maps:
		m.erase("weather")
	d.modules = d.modules.filter(func(x): return x.id != "module.torre")
	for m in d.maps:
		m.modules = m.modules.filter(func(x): return x.module != "module.torre")
	var c := Catalogo.de_dicionario(d)
	igual(Array(c.erros), [], "sem erros")
	certo(c.valido() and not c.item("module.torre").is_empty() and not c.lista("weathers").is_empty(), "ganhou peças e climas")
