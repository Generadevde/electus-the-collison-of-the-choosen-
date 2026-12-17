extends Node3D
## Cena da partida. Opções após "--": --so-bots, --foto=arquivo.png --foto-em=segundos, --catalogo=caminho

@onready var arena: Arena = $Arena
@onready var resolver: CombatResolver = $CombatResolver
@onready var partida: MatchController = $MatchController
@onready var hud: Hud = $HUD


func _ready() -> void:
	var op := Opcoes.ler()
	if op.has("catalogo"):
		Dados.recarregar(op.catalogo)
	if not Dados.catalogo.valido():
		_mostrar_erros()
		return
	var cfg: Dictionary = Sessao.config.duplicate()
	if op.has("br"):
		cfg = Sessao.battle_royale(int(op.br) - 1, "difficulty." + op.get("dificuldade", "normal"), op.get("zona", "1") == "1", "map." + op.get("mapa", "vale"))
	if op.has("modo"):
		cfg = Sessao.de_modo(Dados.catalogo.item("mode." + op.modo))
		if op.has("dificuldade"):
			cfg.dificuldade = "difficulty." + op.dificuldade
	if op.has("inicio"):
		cfg.inicio = op.inicio
	if op.has("magias"):
		cfg.magias = true
	if op.has("semente"):
		cfg.semente = int(op.semente)
	var base_cat := Dados.catalogo
	if cfg.loot and cfg.get("forjadas", true) and not op.has("sem-forja"):
		if cfg.semente == 0:
			cfg.semente = randi() % 1000000 + 1
		Dados.catalogo = base_cat.com_forjadas(cfg.semente)
		tree_exited.connect(func(): Dados.catalogo = base_cat)
	var t0 := Time.get_ticks_msec()
	if op.has("tema"):
		cfg.tema = "theme." + op.tema
	if op.has("mapa"):
		cfg.mapa = "map." + op.mapa
	if op.has("clima"):
		cfg.clima = {"base": "weather." + op.clima}
	arena.montar(Dados.catalogo.mapa(cfg.mapa), Tema.da_partida(Dados.catalogo, cfg), cfg.get("clima", {}))
	if op.has("auto") or op.has("medir"):
		print("arena montada em %d ms" % (Time.get_ticks_msec() - t0))
	partida.so_bots = op.has("so-bots") or cfg.so_bots
	partida.em_ciclo = op.has("medir")
	partida.montar(arena, $Combatants, resolver, cfg)
	hud.montar(partida)
	var esp := Espectador.new()
	add_child(esp)
	esp.montar(resolver)
	partida.espectador = esp
	if cfg.modo == "treino":
		var tr := Treino.new()
		tr.montar(partida, hud)
		add_child(tr)
	if cfg.modo == "regiao":
		var ex := Exploracao.new()
		ex.montar(partida, hud)
		add_child(ex)
	partida.iniciar_rodada()
	PartidaAutomatica.se_pedido(self, op)
	Fotografo.se_pedido(self, op)
	Medidor.se_pedido(self, op)


func _mostrar_erros() -> void:
	var v := VBoxContainer.new()
	v.add_child(Estilo.rotulo("O catálogo tem erros e a partida não pode começar", 30, Color(1, 0.55, 0.45)))
	for e in Dados.catalogo.erros:
		v.add_child(Estilo.rotulo("• " + e, 20))
	var p := Estilo.painel([v])
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	hud.add_child(p)
