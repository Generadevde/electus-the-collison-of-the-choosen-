extends BaseTeste
## Salvamento seguro e relevo. Usa uma pasta própria, nunca a do jogador.

const PASTA := "user://teste_criacoes"


func _preparar() -> void:
	Criacoes.pasta = PASTA
	_limpar()


func _limpar() -> void:
	if DirAccess.dir_exists_absolute(PASTA):
		for f in DirAccess.get_files_at(PASTA):
			DirAccess.remove_absolute(PASTA + "/" + f)


func _fim() -> void:
	_limpar()
	DirAccess.remove_absolute(PASTA)
	Criacoes.pasta = Criacoes.PASTA_PADRAO


func _arena() -> Dictionary:
	return {"id": "map.teste", "name": "Teste", "size_m": 50, "floor": "grama", "border": "muro", "spawns": [[-20, 0], [20, 0]],
		"cover": [], "modules": [], "loot_points": [], "areas": [], "paths": [], "terrain": Relevo.plano().para_dados()}


func _escrever(c: String, txt: String) -> void:
	var f := FileAccess.open(c, FileAccess.WRITE)
	f.store_string(txt)
	f.close()


func test_salva_reabre_e_guarda_backup() -> void:
	_preparar()
	var d := Criacoes.nova("arena", "Minha arena", _arena())
	var id: String = d.creation.id
	igual(Array(Criacoes.salvar(d)), [], "salvou")
	d.creation.name = "Segunda versão"
	igual(Array(Criacoes.salvar(d)), [], "salvou de novo")
	igual(Criacoes.abrir(id).dados.creation.name, "Segunda versão", "reabre a última")
	igual(Catalogo.carregar(Criacoes.caminho(id) + ".bak").dados.creation.name, "Minha arena", "backup tem a anterior")
	certo(not FileAccess.file_exists(Criacoes.caminho(id) + ".tmp"), "sem temporário sobrando")
	igual(Array(Criacoes.duplicar(id)), [], "duplicou")
	igual(Criacoes.listar().size(), 2, "lista as duas")
	Criacoes.apagar(id)
	igual(Criacoes.listar().size(), 1, "apagou só uma")
	_fim()


func test_dado_invalido_nao_substitui_o_anterior() -> void:
	_preparar()
	var d := Criacoes.nova("arena", "Boa", _arena())
	Criacoes.salvar(d)
	var antes := FileAccess.get_file_as_string(Criacoes.caminho(d.creation.id))
	d.maps[-1].spawns = [[-20, 0], [99, 0]]
	certo(not Criacoes.salvar(d).is_empty(), "recusa início fora do mapa")
	igual(FileAccess.get_file_as_string(Criacoes.caminho(d.creation.id)), antes, "arquivo anterior intacto")
	d.creation.id = "../fora"
	certo(not Criacoes.salvar(d).is_empty(), "recusa id com caminho")
	_fim()


func test_arquivo_corrompido_e_recusado_e_backup_sobrevive() -> void:
	_preparar()
	var d := Criacoes.nova("arena", "Primeira", _arena())
	var id: String = d.creation.id
	Criacoes.salvar(d)
	d.creation.name = "Segunda"
	Criacoes.salvar(d)
	_escrever(Criacoes.caminho(id), "{\"schema_version\": 3, \"maps\": [")
	certo(not Criacoes.abrir(id).valido(), "corrompido é recusado")
	certo(not Criacoes.listar()[0].erros.is_empty(), "aparece na lista com erro")
	d.creation.name = "Terceira"
	igual(Array(Criacoes.salvar(d)), [], "salva por cima do corrompido")
	igual(Catalogo.carregar(Criacoes.caminho(id) + ".bak").dados.creation.name, "Primeira", "o corrompido não virou backup")
	igual(Array(Criacoes.restaurar(id)), [], "restaura o backup")
	igual(Criacoes.abrir(id).dados.creation.name, "Primeira", "voltou a versão boa")
	_fim()


func test_versao_futura_nao_e_aberta_nem_sobrescrita() -> void:
	_preparar()
	var d := Criacoes.nova("arena", "Atual", _arena())
	Criacoes.salvar(d)
	var c := Criacoes.caminho(d.creation.id)
	_escrever(c, "{\"schema_version\": 99}")
	certo(not Criacoes.abrir(d.creation.id).valido(), "não abre")
	certo(not Criacoes.salvar(d).is_empty(), "não sobrescreve")
	igual(FileAccess.get_file_as_string(c), "{\"schema_version\": 99}", "arquivo futuro intacto")
	_fim()


func test_relevo_pincel_e_limites() -> void:
	var r := Relevo.plano()
	igual([r.n, r.h.size(), r.origem], [51, 2601, Vector2(-25, -25)], "grade de 51 × 51 a 1 m")
	certo(r.pincelar(Vector2.ZERO, 5.0, 2.0, "elevar"), "elevou")
	perto(r.altura(Vector2.ZERO), 2.0, 0.001, "altura no centro")
	perto(r.altura(Vector2(10, 0)), 0.0, 0.001, "fora do pincel não muda")
	var antes := r.altura(Vector2.ZERO)
	r.pincelar(Vector2.ZERO, 5.0, 1.0, "suavizar")
	certo(r.altura(Vector2.ZERO) < antes, "suavizar baixa o pico")
	r.pincelar(Vector2.ZERO, 5.0, 1.0, "nivelar", 1.0)
	perto(r.altura(Vector2.ZERO), 1.0, 0.001, "nivelar leva ao alvo")
	for i in 20:
		r.pincelar(Vector2.ZERO, 5.0, 2.0, "elevar")
	perto(r.altura(Vector2.ZERO), Relevo.MAX, 0.001, "respeita o máximo")
	var volta := Relevo.de_dados(JSON.parse_string(JSON.stringify(r.para_dados())))
	perto(volta.altura(Vector2(1.3, 0.4)), r.altura(Vector2(1.3, 0.4)), 0.002, "ida e volta pelo JSON")


func test_relevo_malha_e_colisao_coincidem() -> void:
	var r := Relevo.plano()
	r.pincelar(Vector2(3, -4), 8.0, 3.0, "elevar")
	r.pincelar(Vector2(-9, 6), 6.0, 2.0, "rebaixar")
	var corpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = r.forma()
	corpo.add_child(f)
	arvore.root.add_child(corpo)
	await esperar_fisica(3)
	var pior := 0.0
	var esp := corpo.get_world_3d().direct_space_state
	for i in 200:
		var p := Vector2(randf_range(-24, 24), randf_range(-24, 24))
		var k := esp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 30, p.y), Vector3(p.x, -30, p.y)))
		pior = maxf(pior, absf(k.position.y - r.altura(p)) if k else 99.0)
	certo(pior < 0.01, "diferença máxima entre colisão e malha: %.4f m" % pior)
	corpo.queue_free()
	await arvore.process_frame


func test_exportar_importar_e_copias_com_id_proprio() -> void:
	var antes := Criacoes.pasta
	Criacoes.pasta = "user://teste_troca"
	var e := EdicaoArma.nova("Viajante", "class.adaga")
	igual(Array(e.salvar()), [], "salva")
	var id: String = e.doc.creation.id
	var fora := "user://teste_viajante.electus.json"
	igual(Criacoes.exportar(id, fora), "", "exporta")
	igual(Criacoes.importar(fora), "", "importa mesmo já tendo a original")
	igual(Array(Criacoes.duplicar(id)), [], "duplica")
	var alvos := {}
	for c in Criacoes.listar():
		alvos[c.alvo] = true
	igual(alvos.size(), 3, "cada uma com arma própria")
	var cat := Criacoes.catalogo_com("", true)
	certo(alvos.keys().all(func(a): return not cat.arma(a).is_empty()), "as três entram na mesma partida")
	Criacoes.apagar(id)
	igual(Criacoes.importar(fora), "", "volta depois de apagada")
	certo(FileAccess.file_exists(Criacoes.caminho(id)), "com o ID original, que estava livre")
	var n := Criacoes.listar().size()
	for ruim in ["{}", "não é json", JSON.stringify(catalogo().dados)]:
		var f := FileAccess.open(fora, FileAccess.WRITE)
		f.store_string(ruim)
		f.close()
		certo(Criacoes.importar(fora) != "", "recusa arquivo que não é criação")
	igual(Criacoes.listar().size(), n, "nada entrou")
	DirAccess.remove_absolute(fora)
	for c in Criacoes.listar():
		Criacoes.apagar(c.id)
	DirAccess.remove_absolute(Criacoes.pasta)
	Criacoes.pasta = antes


func test_arena_de_600_m_tem_tudo_ao_alcance() -> void:
	var a := Arena.new()
	arvore.root.add_child(a)
	a.montar(catalogo().mapa("map.vastidao"))
	await a.navegacao_pronta()
	igual(Array(a.inalcancaveis()), [], "inícios e loot alcançáveis")
	a.free()
