extends BaseTeste
## Perfil local: recompensa uma vez só, gravação segura, troca sem apagar.

const P := "user://teste_perfil"


func _zerar() -> void:
	for sub in ["/profiles", ""]:
		if DirAccess.dir_exists_absolute(P + sub):
			for f in DirAccess.get_files_at(P + sub):
				DirAccess.remove_absolute(P + sub + "/" + f)
	Perfil.pasta = P
	Perfil._dados = {}


func _partida(id: String, venceu := true) -> Dictionary:
	return {"id": id, "modo": "Battle Royale", "mapa": "Vale", "tema": "theme.medieval", "venceu": venceu, "empate": false, "posicao": 1 if venceu else 7, "participantes": 16,
		"eliminacoes": 3, "dano": 250, "tempo": 120.0, "armas": {"Espada curta": 3}, "personagem": "", "personagem_nome": ""}


func test_recompensa_unica_e_sobrevive_a_reabrir() -> void:
	_zerar()
	var r: Dictionary = catalogo().dados.progression
	var g := Perfil.registrar(_partida("a"), r)
	igual(g.xp, 40 + 80 + 45 + 20, "XP somado")
	igual([g.nivel, g.subiu], [2, true], "subiu de nível")
	igual(Perfil.registrar(_partida("a"), r), {}, "mesma partida não conta de novo")
	Perfil._dados = {}
	igual([int(Perfil.dados().xp), int(Perfil.dados().partidas)], [185, 1], "relido do disco")
	igual(Perfil.registrar(_partida("a"), r), {}, "nem depois de reabrir")
	var curta := _partida("b", false)
	curta.tempo = 3.0
	igual(Perfil.registrar(curta, r), {}, "partida de poucos segundos não vale")


func test_arquivo_corrompido_usa_a_copia() -> void:
	_zerar()
	var r: Dictionary = catalogo().dados.progression
	Perfil.registrar(_partida("a"), r)
	Perfil.registrar(_partida("b"), r)
	var f := FileAccess.open(Perfil.arquivo(), FileAccess.WRITE)
	f.store_string("{quebrado")
	f.close()
	Perfil._dados = {}
	igual(int(Perfil.dados().partidas), 1, "volta à cópia anterior")
	certo(FileAccess.file_exists(Perfil.arquivo() + ".ilegivel"), "o ilegível fica guardado")


func test_trocar_de_perfil_nao_apaga() -> void:
	_zerar()
	Perfil.renomear("Ana")
	Perfil.registrar(_partida("a"), catalogo().dados.progression)
	var id: String = Perfil.dados().id
	certo(Perfil.trocar("", "Novo"), "cria outro")
	igual(int(Perfil.dados().xp), 0, "novo começa do zero")
	igual(Perfil.outros(), [["Ana", id]], "o anterior está na lista")
	certo(Perfil.trocar(id), "volta")
	igual(int(Perfil.dados().xp), 185, "com o XP de antes")


func test_partida_real_registra_uma_vez() -> void:
	_zerar()
	var s := arvore.root.get_node("Sessao")
	var dados := arvore.root.get_node("Dados")
	s.config = s.de_modo(dados.catalogo.item("mode.mata_mata"))
	s.config.semente = 3
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(5)
	m.partida.registrar()
	igual(int(Perfil.dados().partidas), 0, "abandono em pé não conta")
	var eu: Combatente = m.partida.jogador
	m.partida.placar[eu.estado.uid].tempo = 60.0
	for c in m.resolver.participantes:
		c.controlador = null
	m.partida._terminar(m.partida.lado(eu))
	igual(int(Perfil.dados().partidas), 1, "conta ao terminar")
	igual(int(Perfil.dados().vitorias), 1, "como vitória")
	certo(m.partida.recompensa.get("xp", 0) > 0, "com recompensa na tela")
	m.partida.registrar()
	igual(int(Perfil.dados().partidas), 1, "sem duplicar")
	m.queue_free()
	await arvore.process_frame
	await arvore.process_frame
	s.config = s.PADRAO.duplicate()
	_zerar()
