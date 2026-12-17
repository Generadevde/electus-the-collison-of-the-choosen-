extends EditorBase
## Editor de magias: forma e aparência à esquerda, números e efeitos encadeados à direita, demonstração no centro.

var ed: EdicaoMagia
var _esq: VBoxContainer
var _dir: VBoxContainer
var _resumo: Label


func _ready() -> void:
	if Sessao.magia == null:
		Sessao.magia = EdicaoMagia.nova("Minha magia")
	ed = Sessao.magia
	montar_palco()
	_esq = coluna("Editor de magias")
	fixar(Estilo.painel([_esq]), Control.PRESET_TOP_LEFT)
	_dir = coluna("Números e efeitos")
	fixar(Estilo.painel([_dir]), Control.PRESET_TOP_RIGHT)
	rodape(ed.magia.name, ed.renomear, [Estilo.botao("Sair", _sair, 100), Estilo.botao("▶   Testar", testar, 160), Estilo.principal("Salvar", salvar, 160)])
	_montar()
	Fotografo.se_pedido(self, Opcoes.ler())


func _montar() -> void:
	EditorBase.esvaziar(_esq)
	EditorBase.esvaziar(_dir)
	var m := ed.magia
	_esq.add_child(Estilo.escolha("Forma", EdicaoMagia.FORMAS, m.operation, func(x): ed.forma(x); _montar.call_deferred()))
	_esq.add_child(cores(func(c): m.color = c; ed.salvo = false; _relogio = 99.0))
	_esq.add_child(Estilo.rotulo("Efeitos visuais", 18, Color(0.65, 0.72, 0.74)))
	for b in {"projectile": ["projetil", "impacto"], "pulse": ["area"], "shield": ["aura"]}[m.operation]:
		var ops := [["Padrão", ""]]
		var atual := ""
		for v in ed.doc.vfx:
			if v.base == b:
				ops.append([v.name, v.id])
				if m.vfx.has(v.id):
					atual = v.id
		var rot: String = EdicaoEfeito.BASES.filter(func(x): return x[1] == b)[0][0]
		_esq.add_child(Estilo.escolha(rot, ops, atual, func(x): ed.visual(b, x); _relogio = 99.0))
	_esq.add_child(Estilo.marcar("Modo livre (sem limites)", m.balance == "livre", func(x): ed.modo_livre(x); _montar.call_deferred()))
	for g in EdicaoMagia.GERAIS:
		var f := ed.faixa(g[0])
		_esq.add_child(Estilo.deslizador(g[1], f[0], f[1], g[2], m[g[0]], func(x): ed.geral(g[0], x); _resumir(), g[3]))
	_resumo = Estilo.rotulo("", 18)
	_resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_esq.add_child(_resumo)
	for c in EdicaoMagia.CAMPOS[m.operation]:
		_dir.add_child(Estilo.deslizador(c[1], c[2], c[3], c[4], m[m.operation][c[0]], func(x): ed.definir(c[0], x); _resumir(), c[5]))
	for i in mini(m.effects.size() + 1, 2):
		_montar_efeito(i)
	_resumir()


func _montar_efeito(i: int) -> void:
	var l: Array = ed.magia.effects
	var e: Dictionary = l[i] if i < l.size() else {}
	_dir.add_child(HSeparator.new())
	_dir.add_child(Estilo.escolha("%dº efeito" % (i + 2), EdicaoMagia.EFEITOS, e.get("type", ""), func(x): ed.efeito(i, x); _montar.call_deferred()))
	if e.is_empty():
		return
	var v: Array = EdicaoMagia.VALORES[e.type]
	_dir.add_child(Estilo.deslizador(v[0], v[1], v[2], 1, e.value, func(x): e.value = x; ed.salvo = false; _resumir(), v[3]))
	if v[4]:
		_dir.add_child(Estilo.deslizador("Duração", 0.5, 8, 0.5, e.duration_s, func(x): e.duration_s = x; ed.salvo = false; _resumir(), "%.1f s"))
	if e.type != "dash":
		_dir.add_child(Estilo.escolha("Em quem", [["Atingidos", "hit"], ["Em mim", "self"]], e.target, func(x): e.target = x; ed.salvo = false))
	_dir.add_child(Estilo.escolha("Só se", [["Sempre", ""], ["Alvo lento", "slow"]], e.requires, func(x): e.requires = x; ed.salvo = false; _resumir()))


func _resumir() -> void:
	var r: Dictionary = ed.doc.spell_rules
	var ruim := not EdicaoMagia.problemas(ed.magia, r).is_empty()
	_resumo.text = "Força %.0f" % EdicaoMagia.poder(ed.magia, r) + ("" if ed.magia.balance == "livre" else " de %.0f" % EdicaoMagia.orcamento(ed.magia, r))
	if ruim:
		_resumo.text += "\nAumente o custo ou a recarga, ou enfraqueça a magia."
	_resumo.modulate = Color(1, 0.6, 0.5) if ruim else Color.WHITE


func _process(d: float) -> void:
	_relogio += d
	if _relogio < 2.2 or boneco == null:
		return
	_relogio = 0.0
	var ap: AnimationPlayer = boneco.find_children("*", "AnimationPlayer", true, false)[0]
	ap.play("Spellcast_Shoot" if ed.magia.operation == "projectile" else "Spellcast_Raise")
	ap.queue("Idle")
	await get_tree().create_timer(0.35).timeout
	var m := ed.magia.duplicate(true)
	m.model = "cajado"
	# O catálogo da sessão pode não ter os efeitos criados: usa os do arquivo em edição.
	var de := func(base: String) -> Dictionary:
		for v in ed.doc.vfx:
			if v.base == base and m.vfx.has(v.id):
				return {"cor": Color(v.color), "tam": v.size, "dur": v.duration}
		return {"cor": Color(m.color), "tam": 1.0, "dur": 1.0}
	match m.operation:
		"projectile":
			var p: Dictionary = de.call("projetil")
			m.color = "#" + p.cor.to_html(false)
			m.vfx = []
			demonstrar("projetil", p.cor, p.tam, p.dur, 1.0, m)
			await get_tree().create_timer(0.45).timeout
			var i: Dictionary = de.call("impacto")
			demonstrar("impacto", i.cor, i.tam, i.dur, maxf(m.projectile.splash_m, 1.0))
		"pulse":
			var a: Dictionary = de.call("area")
			demonstrar("area", a.cor, a.tam, a.dur, m.pulse.radius_m)
		"shield":
			var a: Dictionary = de.call("aura")
			demonstrar("aura", a.cor, a.tam, a.dur)


func salvar() -> void:
	var e := ed.salvar()
	avisar("Magia salva. Equipe no editor de personagens." if e.is_empty() else "Não foi salva: " + e[0], not e.is_empty())


func testar() -> void:
	var c := Catalogo.de_dicionario(ed.doc)
	if not c.valido():
		avisar(c.erros[0], true)
		return
	Dados.catalogo = c
	Sessao.config = Sessao.treino()
	Sessao.config.merge({"magias": true, "magias_do_jogador": [ed.magia.id], "regime": "livre", "modelo": "mago"}, true)
	Sessao.volta = "res://scenes/EditorMagia.tscn"
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _sair() -> void:
	if sair(ed.salvo):
		Sessao.magia = null
	ed.salvo = true
