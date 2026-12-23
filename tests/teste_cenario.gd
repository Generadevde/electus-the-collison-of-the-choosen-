extends BaseTeste
## Marco 7, sessão 4: editor de cenário — tamanho, pintura do chão, água (lago, rio, mar), hora do dia, miniaturas, cores.


func test_formas_de_agua() -> void:
	var lago := {"center_xz": [0, 0], "radius_m": 5.0, "level_m": -0.3}
	certo(Agua.dentro(lago, Vector2(3, 0), 50) and not Agua.dentro(lago, Vector2(6, 0), 50), "lago: círculo")
	var rio := {"kind": "river", "center_xz": [-10, 0], "radius_m": 2.0, "level_m": -0.3, "path_xz": [[-10, 0], [10, 0], [10, 10]]}
	certo(Agua.dentro(rio, Vector2(0, 1.5), 50), "rio: perto da linha")
	certo(not Agua.dentro(rio, Vector2(0, 3), 50), "rio: fora da largura")
	certo(Agua.dentro(rio, Vector2(11, 5), 50), "rio: segundo trecho")
	var mar := {"kind": "sea", "side": "leste", "center_xz": [25, 0], "radius_m": 8.0, "level_m": -0.4}
	certo(Agua.dentro(mar, Vector2(20, -20), 50) and Agua.dentro(mar, Vector2(80, 0), 50), "mar: faixa do lado leste e além da borda")
	certo(not Agua.dentro(mar, Vector2(15, 0), 50), "mar: não passa da faixa")
	perto(Agua.margem(mar, Vector2(17, 0), 50), 0.0, 0.001, "a margem do mar fica a 8 m da borda")
	certo(Agua.fundo(mar, Vector2(24, 0), 50) < -2.0, "mar fundo longe da margem")
	certo(Agua.fundo(mar, Vector2(17.5, 0), 50) > -1.0, "raso perto da praia")
	igual(Agua.fundo(lago, Vector2(20, 0), 50), INF, "longe da água o fundo não muda")
	var mapa := {"size_m": 50, "water": [lago, mar]}
	igual(Agua.em(mapa, Vector2(22, 3)), mar, "água no ponto")
	igual(Agua.em(mapa, Vector2(10, 10)), {}, "seco")


func test_pintura_do_chao() -> void:
	var r := Relevo.plano(21)
	certo(r.pintar(Vector2.ZERO, 3.0, 2), "pintou areia")
	igual(r.tinta_em(Vector2(1, 1)), 2, "areia no centro")
	igual(r.tinta_em(Vector2(8, 8)), 0, "fora do pincel, nada")
	certo(not r.pintar(Vector2.ZERO, 3.0, 2), "pintar de novo igual não muda nada")
	var d := r.para_dados()
	certo(d.has("paint"), "a pintura vai para os dados")
	igual(Relevo.de_dados(d).tinta, r.tinta, "e volta igual")
	certo(not Relevo.plano(5).para_dados().has("paint"), "sem pintura, sem campo")
	var m := r.malha()
	var cores: PackedColorArray = m.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	certo(cores.size() == r.n * r.n and cores[10 * 21 + 10].g == 1.0, "a malha leva a areia na cor do vértice")
	# redimensionar pelo centro guarda o que cabe
	r.h[10 * 21 + 10] = 2.5
	r.redimensionar(31)
	igual(r.n, 31, "novo lado")
	perto(r.altura(Vector2.ZERO), 2.5, 0.001, "o centro continua no centro")
	igual(r.tinta_em(Vector2.ZERO), 2, "a pintura também")
	perto(r.origem.x, -15.0, 0.001, "grade centrada")


func _edicao() -> EdicaoArena:
	var e := EdicaoArena.nova("Teste do cenário")
	e.adicionar_modulo("module.caixote", Vector2(22, 0))
	e.adicionar_modulo("module.caixote", Vector2(5, 5))
	return e


func test_tamanho_da_arena() -> void:
	var e := _edicao()
	e.mapa.spawns[0] = [-24, 0]
	var saiu := e.redimensionar(40)
	igual(saiu, 1, "o caixote a 22 m saiu")
	igual(e.mapa.size_m, 40, "tamanho novo")
	igual(e.relevo.n, 41, "relevo acompanha")
	igual(e.mapa.spawns[0], [-19.0, 0.0], "início veio para dentro")
	certo(e.remontar, "pede para refazer a arena")
	certo(e.desfazer(), "desfaz")
	igual([e.mapa.size_m, e.relevo.n, e.mapa.modules.size()], [50, 51, 2], "voltou tudo")
	e.relevo.h[25 * 51 + 25] = 3.0      # um morro no centro
	e.relevo.tinta[25 * 51 + 25] = 3
	e.redimensionar(1000)
	igual(e.mapa.size_m, 600, "no máximo 600 m")
	igual([e.relevo.passo, e.relevo.n], [4.0, 151], "grade de 4 m, 151 amostras")
	certo(e.relevo.altura(Vector2.ZERO) > 0.5, "o morro do centro continua lá")
	igual(e.fechar(), PackedStringArray(), "arena gigante válida no esquema")
	e.redimensionar(240)
	igual([e.relevo.passo, e.relevo.n], [2.0, 121], "240 m: grade de 2 m")
	igual(EdicaoArena.passo_para(150), 1.0, "até 150 m, 1 m")


func test_agua_no_editor() -> void:
	var e := _edicao()
	e.adicionar_agua({"kind": "lake", "center_xz": [-10, -10], "radius_m": 4.0, "level_m": -0.3})
	certo(e.relevo.altura(Vector2(-10, -10)) < -1.0, "lago escavado abaixo da água")
	perto(e.relevo.altura(Vector2(10, 10)), 0.0, 0.001, "longe do lago o chão não muda")
	e.adicionar_agua({"kind": "river", "center_xz": [-20, 10], "radius_m": 2.0, "level_m": -0.3, "path_xz": [[-20, 10], [0, 12], [20, 10]]})
	certo(e.relevo.altura(Vector2(0, 12)) < -0.3, "leito do rio escavado")
	e.adicionar_agua({"kind": "sea", "side": "sul", "center_xz": [0, 0], "radius_m": 10.0, "level_m": -0.4})
	igual(e.mapa.water[2].center_xz, [0.0, 25.0], "o mar guarda a borda do lado")
	certo(e.relevo.altura(Vector2(0, 23)) < -2.0, "o mar desce como praia")
	e.relevo.pintar(Vector2(0, 0), 4.0, 3)
	e.mapa.weather.hour = 18.5
	igual(e.fechar(), PackedStringArray(), "lago, rio, mar, pintura e hora passam no esquema")
	certo(e.mapa.terrain.has("paint"), "pintura salva no relevo")
	certo(e.apagar_agua_em(Vector2(-10, -10)), "apagou o lago")
	igual(e.mapa.water.size(), 2, "sobram rio e mar")
	e.desfazer()
	igual(e.mapa.water.size(), 3, "desfazer devolve o lago")
	# redimensionar leva a borda do mar junto
	e.redimensionar(60)
	igual(e.mapa.water[2].center_xz, [0.0, 30.0], "mar acompanha o tamanho")
	# o desenho de cada água
	igual(Arena.malha_agua(e.mapa.water[0], 60).surface_get_array_len(0), 48 * 3, "lago é um disco de 48 fatias")
	certo(Arena.malha_agua(e.mapa.water[1], 60).surface_get_array_len(0) > 30, "rio é uma faixa com juntas")
	var pm := Arena.malha_agua(e.mapa.water[2], 60) as PlaneMesh
	certo(pm and pm.center_offset.z > 20.0, "mar começa na margem e vai para o sul")


func test_cores_dos_materiais() -> void:
	var e := _edicao()
	certo(not e.mapa.has("ground"), "começa sem cores próprias")
	e.definir_cor("sand", Color(1, 0.5, 0))
	igual(e.mapa.ground.sand, "#ff8000", "cor guardada")
	igual(e.mapa.ground.grass_a, EdicaoArena.CORES_PADRAO.grass_a, "as outras vêm do padrão")
	igual(e.fechar(), PackedStringArray(), "cores válidas no esquema")
	e.desfazer()
	certo(not e.mapa.has("ground"), "desfazer tira as cores")


func test_hora_do_dia() -> void:
	perto(Clima.noite_da_hora(12.0), 0.0, 0.001, "meio-dia")
	perto(Clima.noite_da_hora(0.0), 1.0, 0.001, "meia-noite")
	certo(Clima.noite_da_hora(18.0) < 0.2, "às 18 h ainda há luz")
	certo(Clima.noite_da_hora(20.0) > 0.95, "às 20 h é noite")
	certo(Clima.dourado_da_hora(18.0) > 0.5 and Clima.dourado_da_hora(6.2) > 0.5, "luz dourada no pôr e no nascer do sol")
	perto(Clima.dourado_da_hora(12.0), 0.0, 0.001, "nenhuma ao meio-dia")
	var c := Clima._so_campos(Clima.resolver(catalogo(), {}, {"base": "weather.limpo", "hour": 22.0}))
	perto(c.night, 1.0, 0.001, "a noite da hora entra no clima (visão de todos)")
	certo(not Clima._so_campos(Clima.resolver(catalogo(), {}, {"base": "weather.limpo"})).has("hour"), "sem hora, nada muda")


func test_miniatura() -> void:
	var e := _edicao()
	e.adicionar_agua({"kind": "sea", "side": "norte", "center_xz": [0, 0], "radius_m": 10.0, "level_m": -0.4})
	e.fechar()
	var tex := Minimapa.pintar(e.mapa)
	certo(tex != null, "miniatura desenhada")
	var img := tex.get_image()
	var agua := img.get_pixel(img.get_width() / 2, 4)
	var seco := img.get_pixel(img.get_width() / 2, img.get_height() - 4)
	certo(agua.b > agua.r and agua != seco, "o mar aparece na miniatura")


func test_modo_gigante_com_100() -> void:
	var m: Dictionary = catalogo().item("mode.gigante")
	igual([int(m.participants), m.map], [100, "map.vastidao"], "modo Gigante: 100 na Vastidão")
	certo(catalogo().item("map.vastidao").size_m >= 500, "a Vastidão é gigante")
	igual(catalogo().erros, PackedStringArray(), "catálogo válido com 100 participantes")
