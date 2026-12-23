extends BaseTeste
## Sons próprios, canais de volume e estado da trilha.

const P := "user://teste_audio"


func _limpar() -> void:
	if DirAccess.dir_exists_absolute(P):
		for f in DirAccess.get_files_at(P):
			DirAccess.remove_absolute(P + "/" + f)
		DirAccess.remove_absolute(P)
	AudioProprio.pasta = "user://audio"


func test_importar_associar_e_apagar() -> void:
	_limpar()
	AudioProprio.pasta = P
	var origem := ProjectSettings.globalize_path("user://teste_bip.wav")
	Sons.fluxo("clique").save_to_wav(origem)
	igual(AudioProprio.importar(origem), "", "WAV aceito")
	igual(AudioProprio.importar(origem), "", "outra cópia")
	var ids := AudioProprio.lista().map(func(r): return r.id)
	AudioProprio.mudar(ids[0], "gatilho", "impacto")
	AudioProprio.mudar(ids[1], "gatilho", "impacto")
	igual(AudioProprio.lista().map(func(r): return r.gatilho), ["", "impacto"], "um arquivo por momento")
	AudioProprio.mudar(ids[1], "volume", 0.4)
	AudioProprio._de = ""
	igual(AudioProprio.para("impacto").volume, 0.4, "relido do disco")
	certo(AudioProprio.para("bloqueio").is_empty(), "os outros seguem com o som do jogo")
	AudioProprio.apagar(ids[1])
	certo(AudioProprio.para("impacto").is_empty(), "apagado volta ao padrão")
	var ruim := FileAccess.open("user://teste_ruim.ogg", FileAccess.WRITE)
	ruim.store_string("isto não é áudio")
	ruim.close()
	certo(AudioProprio.importar("user://teste_ruim.txt") != "", "extensão recusada")
	igual(AudioProprio.lista().size(), 1, "lista intacta")
	DirAccess.remove_absolute("user://teste_ruim.ogg")
	DirAccess.remove_absolute(origem)
	_limpar()


func test_canais_e_arquivos_da_trilha() -> void:
	for c in ["Musica", "Ambiente", "Combate", "Interface"]:
		certo(AudioServer.get_bus_index(c) > 0, "canal " + c)
	var T: GDScript = load("res://scripts/util/trilha.gd")
	for t in T.TEMAS:
		var duracoes := {}
		for k in ["base", "combate", "final"]:
			duracoes[snappedf(load("res://assets/electus/audio/%s_%s.ogg" % [t, k]).get_length(), 0.01)] = true
		igual(duracoes.size(), 1, "camadas do tema %s do mesmo tamanho" % t)
		certo(ResourceLoader.exists("res://assets/electus/audio/ambiente_%s.ogg" % t), "ambiente de " + t)
	for f in ["cidade", "torneio", "chefe", "fogueira", "menu", "mundo", "vitoria", "derrota", "chuva", "vento", "trovao"]:
		certo(ResourceLoader.exists("res://assets/electus/audio/%s.ogg" % f), "faixa " + f)


## Todo som que o jogo pede existe, tem variações e as armas e magias de todos os tipos acham o seu.
func test_efeitos_sonoros() -> void:
	certo(Sons.nomes().size() > 120, "biblioteca de efeitos: %d sons" % Sons.nomes().size())
	# Nomes escritos no código: Sons.tocar(x, "nome"...), Sons.interface("nome"...), _som(..., "nome"...)
	var pedidos := {}
	var re := RegEx.new()
	re.compile("\"((?:passo|sopro|tiro|laser|mg|fm|quebra|apanhar|sacar|pente|escudo|bloqueio|impacto)_[a-z_]+|[a-z]+)\"")
	var pastas := ["res://scripts"]
	while not pastas.is_empty():
		var p: String = pastas.pop_back()
		for d in DirAccess.get_directories_at(p):
			pastas.append(p + "/" + d)
		for f in DirAccess.get_files_at(p):
			if not f.ends_with(".gd") or f == "sons.gd":
				continue
			for linha in FileAccess.get_file_as_string(p + "/" + f).split("\n"):
				if linha.contains("Sons.tocar") or linha.contains("Sons.interface") or linha.contains("_som(") or linha.contains("MagiaVisual.som("):
					for m in re.search_all(linha):
						var n := m.get_string(1)
						if Sons.existe(n) or n.contains("_") or linha.contains("Sons.interface(\"%s\"" % n) or linha.contains(", \"%s\")" % n):
							pedidos[n] = f
	for n in pedidos:
		if n in ["vitoria", "derrota", "lancar", "impacto", "area", "rain", "summon", "turret", "totem", "heal", "metal", "pedra", "vidro", "pano", "palha", "gelo", "paralisia", "raiz", "passiva", "ompr", "end", "magia", "splash_m", "recipe", "id", "spell", "theme", "build", "futurista", "ferrolho", "escopeta"]:
			continue
		certo(Sons.existe(n), "som \"%s\" pedido em %s existe" % [n, pedidos[n]])
	for n in ["passo_grama", "passo_pedra", "passo_metal", "passo_agua", "corte", "pancada", "bloqueio", "tiro_fuzil", "laser_fuzil", "explosao", "clique"]:
		certo(Sons.variacoes(n) >= 2, "%s tem variações" % n)
	# Magias: todo elemento tem os três momentos, e toda forma tem o seu som.
	for e in catalogo().dados.magic.elements:
		for q in ["lancar", "impacto", "area"]:
			certo(Sons.variacoes("mg_%s_%s" % [String(e.id).trim_prefix("element."), q]) >= 2, "%s %s" % [e.id, q])
	for f in ["fm_preparo", "fm_projetil", "fm_cone", "fm_pulso", "fm_area", "fm_parede", "fm_avanco", "fm_feixe", "fm_chuva", "fm_armadilha", "fm_escudo", "fm_invocar", "fm_torreta", "fm_torre", "fm_passiva_liga", "fm_passiva_desliga"]:
		certo(Sons.variacoes(f) >= 2, f)
	# Armas: toda arma do catálogo e trezentas forjadas acham som de balanço, tiro, acerto e saque.
	var armas: Array = catalogo().dados.weapons.duplicate()
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for k in 300:
		armas.append(Forja.arma(Forja.sortear(r, ["theme.medieval", "theme.contemporaneo", "theme.futurista"][k % 3]), catalogo().dados))
	var usados := {}
	for a in armas:
		for n in [Sons.de_tiro(a) if a.kind == "projectile" else Sons.de_balanco(a), Sons.de_acerto(a), Sons.de_saque(a), Sons.de_bloqueio(a)]:
			usados[n] = true
			certo(Sons.variacoes(n) >= 2, "%s: %s" % [a.id, n])
	for n in ["sopro_leve", "sopro_lamina", "sopro_pesado", "corte", "pancada", "tiro_pistola", "tiro_fuzil", "tiro_rajada", "tiro_espingarda", "tiro_besta", "laser_pistola", "laser_fuzil", "laser_rajada", "laser_pesado", "bloqueio_madeira"]:
		certo(usados.has(n), "alguma arma usa " + n)
	igual(Sons.momento("tiro_fuzil"), "disparo", "tiros seguem o som do jogador para disparo")
	igual(Sons.momento("corte"), "impacto", "acertos seguem o som do jogador para impacto")
	Sons.aguas = [{"center_xz": [5, 5], "radius_m": 3.0, "level_m": 0.1}]
	Sons.piso = "passo_grama"
	igual(Sons.passo_em(Vector3(5, 0, 6)), "passo_agua", "dentro do lago o passo é de água")
	igual(Sons.passo_em(Vector3(20, 0, 6)), "passo_grama", "fora, o do chão")
	igual(Sons.passo_em(Vector3(5, 2, 6)), "passo_grama", "acima da água (numa ponte), o do chão")
	Sons.aguas = [{"center_xz": [0, 25], "radius_m": 10.0, "level_m": 0.0, "kind": "sea", "side": "sul"}]
	Sons.aguas_lado = 50.0
	igual(Sons.passo_em(Vector3(0, -0.5, 20)), "passo_agua", "no mar, perto do lado sul")
	igual(Sons.passo_em(Vector3(0, -0.5, 10)), "passo_grama", "fora do mar")
	Sons.aguas = []
	# Em cima de um piso de casa girado 90°, de 4 × 4 m a 4 m de altura, o passo é de construção.
	Sons.estruturas = [[Vector2(10, 10), PI / 2, 2.0, 2.0, 3.6, 4.6]]
	Sons.piso_alto = "passo_madeira"
	igual(Sons.passo_em(Vector3(11.5, 4.0, 10)), "passo_madeira", "no andar de cima pisa em madeira")
	igual(Sons.passo_em(Vector3(11.5, 0.0, 10)), "passo_grama", "embaixo dele é o chão do mapa")
	igual(Sons.passo_em(Vector3(13.0, 4.0, 10)), "passo_grama", "fora do piso também")
	Sons.estruturas = []
	for n in ["mensagem", "vazio", "sem_energia", "fm_armadilha_dispara", "flecha_crava", "granada_quica", "agua_mergulho", "missao", "descoberta", "equipar"]:
		certo(Sons.existe(n), "som %s existe" % n)


func test_trilha_segue_a_partida() -> void:
	var s := arvore.root.get_node("Sessao")
	var T: GDScript = load("res://scripts/util/trilha.gd")
	s.config = s.de_modo(catalogo().item("mode.equipes"))
	s.config.semente = 2
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	var p: MatchController = m.partida
	igual(T.avaliar(null, false), 0, "sem partida: menu")
	igual(T.avaliar(p, false), 1, "explorar")
	igual(T.avaliar(p, true), 2, "combate")
	for c in m.resolver.participantes.slice(3):
		c.estado.vida = 0
		c.estado.morrer()
	igual(T.avaliar(p, false), 3, "três vivos: final")
	p.terminou = true
	igual(T.avaliar(p, true), 4, "resultado")
	m.queue_free()
	await arvore.process_frame
	await arvore.process_frame
	s.config = s.PADRAO.duplicate()
