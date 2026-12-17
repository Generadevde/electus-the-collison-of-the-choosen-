class_name PartidaAutomatica
extends Node
## Partida só de bots pela linha de comando. Sai com 0 se houver resultado legítimo no tempo-limite, 1 se não.
## Uso: godot --headless --fixed-fps 60 --path . -- --auto --br=8 --semente=1 [--limite=900]

var main: Node
var limite := 900.0
var _t := 0.0
var _passos := 0
var apanhados := 0
var entre_bots := 0


static func se_pedido(m: Node, op: Dictionary) -> void:
	if op.has("auto"):
		var p := PartidaAutomatica.new()
		p.main = m
		p.limite = float(op.get("limite", "900"))
		m.add_child(p)


func _ready() -> void:
	main.partida.rodada_terminada.connect(_fim)
	main.resolver.impacto.connect(func(a, _b, _d, _g): if a: entre_bots += 1)
	for c in main.resolver.participantes:
		c.apanhou.connect(func(): apanhados += 1)


func _physics_process(delta: float) -> void:
	_t += delta
	_passos += 1
	if _passos % 120 == 0 and main.resolver.loot:
		var p: PackedStringArray = main.resolver.loot.auditar(main.resolver.participantes)
		if not p.is_empty():
			_sair("ITENS INCONSISTENTES aos %.0f s: %s" % [_t, ", ".join(p)], 1)
	if _t > limite:
		var resta := []
		for c in main.partida.vivos():
			resta.append("%s(%s) em %s" % [c.estado.nome, c.controlador.estado_txt if c.controlador is BotBrain else "?", str(c.global_position.round())])
		_sair("SEM VENCEDOR em %.0f s; vivos: %s" % [limite, ", ".join(resta)], 1)


func _fim(v: Combatente) -> void:
	await get_tree().physics_frame
	var r := main.partida as MatchController
	if not r.fim_da_serie:
		return
	if main.resolver.loot:
		var p: PackedStringArray = main.resolver.loot.auditar(main.resolver.participantes)
		if not p.is_empty():
			_sair("ITENS INCONSISTENTES no fim: " + ", ".join(p), 1)
			return
	var elim := 0
	for x in r.placar.values():
		elim += x.eliminacoes
	_sair("%s | %d participantes | %.0f s | %d eliminações por golpe | %d itens apanhados | %d acertos" % [
		("vencedor: " + r.nome_lado(r.lado_vencedor)) if v else "empate", r.placar.size(), _t, elim, apanhados, entre_bots], 0)


func _sair(txt: String, codigo: int) -> void:
	print("AUTO ", "OK " if codigo == 0 else "FALHA ", txt)
	set_physics_process(false)
	get_tree().quit(codigo)
