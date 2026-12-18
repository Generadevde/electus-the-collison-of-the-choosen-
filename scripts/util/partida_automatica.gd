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
var _lendarias := false
var _uso := {}   ## com --auditar: o que os bots usaram de fato


static func se_pedido(m: Node, op: Dictionary) -> void:
	if op.has("auto"):
		var p := PartidaAutomatica.new()
		p.main = m
		p.limite = float(op.get("limite", "900"))
		p._lendarias = op.get("auditar", "") == "lendarias"
		if op.has("auditar"):
			Sons.contar = true
			p._uso = {"magias": {}, "elementos": {}, "ativas": {}, "modos": {}, "passivas": {}, "modulos": {}, "forjadas": {}, "raridades": {}, "tiros": 0}
		m.add_child(p)


func _ready() -> void:
	main.partida.rodada_terminada.connect(_fim)
	main.resolver.impacto.connect(func(a, _b, _d, _g): if a: entre_bots += 1)
	for c in main.resolver.participantes:
		c.apanhou.connect(func(): apanhados += 1)
	if not _uso.is_empty():
		main.resolver.magia.connect(_viu_magia)
		main.resolver.impacto.connect(_viu_impacto)
	if _lendarias:  # todos começam com arma e traje lendários do tema, para ver as ativas em uso
		var r := RandomNumberGenerator.new()
		r.seed = 5
		var temas: Array = Dados.catalogo.dados.themes.filter(func(t): return t.include.is_empty()).map(func(t): return t.id)
		var tema: String = get_node("/root/Sessao").config.get("tema", "")
		if not temas.has(tema):
			tema = temas[0]
		for c in main.resolver.participantes:
			c.estado.armas[0] = Forja.arma(Forja.sortear(r, tema, {"rarity": "lendaria"}), Dados.catalogo.dados)
			c.estado.vestir([Forja.sortear(r, tema, {"rarity": "lendaria", "group": "armadura"})])


func _mais(grupo: String, chave: String) -> void:
	_uso[grupo][chave] = _uso[grupo].get(chave, 0) + 1


func _viu_magia(_quem: Combatente, m: Dictionary) -> void:
	if String(m.id).begins_with("spell.ativa_"):
		_mais("ativas", m.name)
		return
	_mais("magias", m.operation)
	if m.has("recipe"):
		_mais("elementos", String(m.recipe.element).get_slice(".", 1) + ("+" + String(m.recipe.element2).get_slice(".", 1) if m.recipe.get("element2", "") != "" else ""))


func _viu_impacto(a: Combatente, _b: Combatente, _d: int, _g: bool) -> void:
	if a == null:
		return
	var arma := a.estado.arma_atual()
	if arma.has("build"):
		_mais("forjadas", Forja.familia(arma.build.family).name)
		_mais("raridades", arma.get("rarity", "?"))
		for el in arma.get("elements", []):
			_mais("modulos", el)


func _auditar_passo() -> void:
	for c in main.resolver.participantes:
		var e: EstadoCombate = c.estado
		if not e.vivo():
			continue
		if e.modo[e.espaco] > 0 and e.em_golpe() and e.tempo_fase < 0.02:
			_mais("modos", e.armas[e.espaco].modes[0])
		for i in e.magias.size():
			if e.ligadas[i] and _passos % 60 == 0:
				_mais("passivas", e.magias[i].name)
		_uso.tiros += e.tiros


func _physics_process(delta: float) -> void:
	_t += delta
	_passos += 1
	if not _uso.is_empty():
		_auditar_passo()
	if _passos % 120 == 0 and main.resolver.loot and not _lendarias:  # as armas trocadas à força não entram na conta dos itens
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
	if main.resolver.loot and not _lendarias:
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
	for k in _uso:
		print("USO ", k, " ", JSON.stringify(_uso[k]))
	if Sons.contar:
		print("USO sons ", JSON.stringify(Sons.tocados))
	set_physics_process(false)
	get_tree().quit(codigo)
