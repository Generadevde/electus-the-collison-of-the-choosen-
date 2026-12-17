extends BaseTeste


func _com(mudar: Callable) -> Catalogo:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Catalogo.CAMINHO_PADRAO))
	mudar.call(d)
	return Catalogo.de_dicionario(d)


func _erro_contem(c: Catalogo, partes: Array) -> void:
	certo(not c.valido(), "deveria recusar")
	var txt := "\n".join(c.erros)
	for p in partes:
		certo(txt.contains(p), "erro deveria citar '%s'; veio: %s" % [p, txt])


func test_catalogo_do_jogo_valido() -> void:
	var c := catalogo()
	certo(c.valido(), "catálogo válido: " + "\n".join(c.erros))
	igual(int(c.arma("weapon.espada").damage), 25, "dano da espada")


func test_campo_ausente_mostra_campo_e_id() -> void:
	_erro_contem(_com(func(d): d.weapons[1].erase("damage")), ["damage", "weapon.martelo"])


func test_limite_mostra_campo_e_id() -> void:
	_erro_contem(_com(func(d): d.weapons[0].arc_deg = 999), ["arc_deg", "weapon.espada"])


func test_id_duplicado() -> void:
	_erro_contem(_com(func(d): d.weapons[1].id = "weapon.espada"), ["weapon.espada", "duplicado"])


func test_referencia_ausente() -> void:
	_erro_contem(_com(func(d): d.actors[0].weapons[1] = "weapon.nada"), ["weapon.nada", "actor.duelista"])


func test_versao_futura() -> void:
	_erro_contem(_com(func(d): d.schema_version = 999), ["schema_version"])


func test_inicio_bloqueado() -> void:
	_erro_contem(_com(func(d): d.maps[0].spawns[0] = [0, 5]), ["bloqueado", "map.patio"])


func test_json_quebrado() -> void:
	var c := Catalogo.new()
	c.de_texto("{ \"weapons\": [ }")
	certo(not c.valido(), "JSON quebrado deve ser recusado")
