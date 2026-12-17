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
	arena.montar(Dados.catalogo.lista("maps")[0])
	partida.so_bots = op.has("so-bots")
	partida.em_ciclo = op.has("medir")
	partida.montar(arena, $Combatants, resolver)
	hud.montar(partida)
	partida.iniciar_rodada()
	if partida.so_bots:
		var esp := Espectador.new()
		add_child(esp)
		esp.montar(resolver)
		esp.ativar()
		partida.espectador = esp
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
