extends EditorBase
## Editor de magias: elemento e forma à esquerda, toque, força e resumo à direita, a magia de verdade no centro.
## As magias antigas, sem receita, continuam com os controles de antes.

const ROTULOS := {"damage": ["Dano", "%.0f"], "reach_m": ["Alcance", "%.1f m"], "radius_m": ["Tamanho", "%.1f m"], "duration_s": ["Duração", "%.1f s"], "splash_m": ["Explosão", "%.1f m"],
	"arc_deg": ["Abertura", "%.0f°"], "push_m": ["Empurrão", "%.1f m"], "length_m": ["Comprimento", "%.1f m"], "height_m": ["Altura", "%.1f m"], "hp": ["Resistência", "%.0f"], "dist_m": ["Distância", "%.1f m"],
	"count": ["Quantas", "%.0f"], "blast_m": ["Explosão", "%.1f m"], "amount": ["Absorve", "%.0f"], "retort": ["Troco", "%.0f"], "speed_mps": ["Velocidade", "%.0f m/s"], "strength": ["Força do bônus", "%.2f"], "tick_s": ["Intervalo", "%.1f s"]}


var ed: EdicaoMagia
var _esq: VBoxContainer
var _dir: VBoxContainer
var _resumo: Label
var _nome: LineEdit
var _ator: Combatente


func _ready() -> void:
	if Sessao.magia == null:
		Sessao.magia = EdicaoMagia.por_receita()
	ed = Sessao.magia
	montar_palco()
	if ed.magia.has("recipe"):  # mais alto: áreas e paredes precisam do chão à vista
		var cam: Camera3D = find_children("*", "Camera3D", true, false)[-1]
		cam.position = Vector3(0, 5.2, 23)
		cam.rotation_degrees.x = -24
	_esq = coluna("Editor de magias")
	fixar(Estilo.painel([_esq]), Control.PRESET_TOP_LEFT)
	_dir = coluna("Toque e força" if ed.magia.has("recipe") else "Números e efeitos")
	fixar(Estilo.painel([_dir]), Control.PRESET_TOP_RIGHT)
	rodape(ed.magia.name, ed.renomear, [Estilo.botao("Sair", _sair, 100), Estilo.botao("▶   Testar", testar, 160), Estilo.principal("Salvar", salvar, 160)])
	_nome = ui.find_children("*", "LineEdit", true, false)[0]
	_montar()
	Fotografo.se_pedido(self, Opcoes.ler())


func _montar() -> void:
	EditorBase.esvaziar(_esq)
	EditorBase.esvaziar(_dir)
	if ed.magia.has("recipe"):
		_montar_receita()
		return
	var m := ed.magia
	_esq.add_child(Estilo.botao("Refazer com elementos e formas", func(): ed.refazer(); Sessao.magia = ed; get_tree().reload_current_scene.call_deferred()))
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


func _mudar(campo: String, v: Variant) -> void:
	ed.receita(campo, v)
	_nome.text = ed.magia.name
	_relogio = 99.0
	_montar.call_deferred()


func _montar_receita() -> void:
	var m := ed.magia
	var r: Dictionary = m.recipe
	var regras: Dictionary = ed.doc.magic
	var cor := Color(m.color)
	var cinza := Color(0.65, 0.72, 0.74)
	_esq.add_child(Estilo.rotulo("1 · Elemento", 18, cinza))
	var g := GridContainer.new()
	g.columns = 4
	for x in regras.elements:
		g.add_child(_travar("elements", x.id, GlifoMagia.Botao.novo(x.name, x.text, Color(x.color), x.id == r.element, func(t, c, raio): GlifoMagia.elemento(t, x.id.trim_prefix("element."), c, raio, Color(x.color)), _mudar.bind("element", x.id))))
	_esq.add_child(g)
	# Mistura: um segundo elemento, mais fraco, por um pouco mais de energia.
	var outros: Array = regras.elements.filter(func(y): return y.id != r.element and (not Sessao.oficina or Jornada.tem_peca("elements", y.id)))
	var mistura := Estilo.escolha("Misturar com", [["Nada", ""]] + outros.map(func(y): return [y.name, y.id]), r.get("element2", ""), func(x): _mudar("element2", x))
	mistura.tooltip_text = "Os dois efeitos acontecem, cada um com %.0f%% da força, por %.0f%% mais energia. Alguns pares viram outra coisa: magma, nevasca, trovão…" % [regras.blend.share * 100.0, (regras.blend.cost_factor - 1.0) * 100.0]
	_esq.add_child(mistura)
	_esq.add_child(Estilo.rotulo("2 · Forma", 18, cinza))
	g = GridContainer.new()
	g.columns = 4
	for x in regras.forms:
		g.add_child(_travar("forms", x.id, GlifoMagia.Botao.novo(x.name, x.text, cor, x.id == r.form, func(t, c, raio): GlifoMagia.forma(t, x.operation, c, raio, cor), _mudar.bind("form", x.id))))
	_esq.add_child(g)
	var dado := Estilo.botao("Surpreenda-me", func(): ed.sortear(); _nome.text = ed.magia.name; _relogio = 99.0; _montar.call_deferred())
	if not Sessao.oficina:
		_esq.add_child(dado)
	_dir.add_child(Estilo.rotulo("3 · Toque especial", 18, cinza))
	g = GridContainer.new()
	g.columns = 2
	var toques: Array = [{"id": "", "name": "Nenhum", "text": "Mais barata."}] + Magia.achar(regras, "forms", r.form).touches.map(func(t): return Magia.achar(regras, "touches", t))
	for x in toques:
		var b := Estilo.botao(x.name, _mudar.bind("touch", x.id))
		b.tooltip_text = x.text
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 17)
		if x.id == r.touch:
			b.add_theme_stylebox_override("normal", Estilo.caixa(Color(cor.r * .25, cor.g * .25, cor.b * .25, .95), cor, 2))
		g.add_child(_travar("touches", x.id, b))
	_dir.add_child(g)
	_dir.add_child(Estilo.rotulo("4 · Força", 18, cinza))
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.05
	s.value = r.power
	s.custom_minimum_size.y = 28
	s.value_changed.connect(func(v): ed.receita("power", v); _resumir_receita())
	_dir.add_child(s)
	var pontas := HBoxContainer.new()
	var leve := Estilo.rotulo("Rápida e leve", 15, cinza)
	leve.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pontas.add_child(leve)
	pontas.add_child(Estilo.rotulo("Lenta e devastadora", 15, cinza))
	_dir.add_child(pontas)
	_dir.add_child(HSeparator.new())
	_resumo = Estilo.rotulo("", 17)
	_resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_resumo.custom_minimum_size.x = 400
	_dir.add_child(_resumo)
	if not Sessao.oficina:
		_dir.add_child(Estilo.marcar("Avançado: modo livre", m.balance == "livre", func(x): ed.modo_livre(x); _montar.call_deferred()))
	if m.balance == "livre":
		var caixa := VBoxContainer.new()
		caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for k in EdicaoMagia.GERAIS:
			caixa.add_child(Estilo.deslizador(k[1], EdicaoMagia.LIVRE[k[0]][0], EdicaoMagia.LIVRE[k[0]][1], k[2], m[k[0]], func(v): ed.geral(k[0], v); _resumir_receita(), k[3]))
		var base: Dictionary = Magia.achar(regras, "forms", r.form).base
		for k in base:
			if ROTULOS.has(k) and base[k][0] != base[k][1]:
				var topo: float = maxf(base[k][1], base[k][0])
				caixa.add_child(Estilo.deslizador(ROTULOS[k][0], snappedf(minf(base[k][0], base[k][1]) * 0.5, 0.1), topo * 1.8, 1.0 if topo > 12 else 0.1, m[m.operation][k], func(v): ed.definir(k, v); _resumir_receita(), ROTULOS[k][1]))
		var rolar := ScrollContainer.new()
		rolar.custom_minimum_size = Vector2(400, 190)
		rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		rolar.add_child(caixa)
		_dir.add_child(rolar)
	_resumir_receita()


## Na jornada, peças ainda não aprendidas aparecem apagadas.
func _travar(grupo: String, id: String, b: Button) -> Button:
	if Sessao.oficina and id != "" and not Jornada.tem_peca(grupo, id):
		b.disabled = true
		b.modulate = Color(1, 1, 1, 0.28)
		b.tooltip_text = "Você ainda não aprendeu."
	return b


func _resumir_receita() -> void:
	var m := ed.magia
	var b: Dictionary = m[m.operation]
	var l := PackedStringArray()
	for k in ["damage", "count", "amount", "retort", "radius_m", "reach_m", "blast_m", "duration_s", "hp", "dist_m"]:
		if b.has(k):
			l.append("%s %s" % [ROTULOS[k][0], ROTULOS[k][1] % b[k]] + (" a cada %.1f s" % b.tick_s if k == "damage" and b.has("tick_s") else ""))
	var custo := "Ligar custa %.0f  ·  Ligada, gasta %.1f de energia por segundo" % [m.cost, m.passive.drain_ps] if m.operation == "passive" else "Energia %.0f  ·  Recarga %.1f s  ·  Preparo %.2f s" % [m.cost, m.cooldown_s, m.cast_s]
	_resumo.text = "%s\n\n%s%s" % [Magia.explicar(m, ed.doc.magic), "  ·  ".join(l) + "\n\n" if not l.is_empty() else "", custo]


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
	if ed.magia.has("recipe"):
		_demonstrar_receita()
		return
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


## Mostra a magia de verdade, com um boneco de treino levando. São as mesmas regras e o mesmo visual da partida.
func _demonstrar_receita() -> void:
	if boneco == null or _relogio < (8.0 if ed.magia.operation in ["summon", "turret", "totem"] else 3.6):
		return
	_relogio = 0.0
	if _ator == null:
		_palco_de_verdade()
	_resolver.limpar()
	for c in [_ator, _alvo]:
		_resolver.registrar(c)
		c.reviver(Vector3(-2.6, 0, 14) if c == _ator else Vector3(2.4, 0, 14))
		c.estado.vida_max = 999
		c.estado.vida = 999
		c.olhar_para(Vector3.RIGHT if c == _ator else Vector3.LEFT)
	var m := ed.magia.duplicate(true)
	_ator.estado.equipar_magias([m])
	_ator.estado.vida = 900
	_ator.estado.conjurar(0)


var _resolver: CombatResolver
var _alvo: Combatente


class Ensaio extends Node:
	var dono: Combatente
	var alvo: Combatente
	func ler_intencao() -> Intencao:
		var i := Intencao.new()
		i.olhar = dono.frente
		i.mira = alvo.global_position + Vector3.UP * 0.9
		return i


func _palco_de_verdade() -> void:
	boneco.visible = false
	_resolver = CombatResolver.new()
	add_child(_resolver)
	var cat := Dados.catalogo
	for k in 2:
		var c := Combatente.new()
		c.configurar(EstadoCombate.new(cat.ator("actor.duelista"), cat), "feiticeira" if k == 0 else "cavaleiro")
		add_child(c)
		if k == 0:
			_ator = c
		else:
			_alvo = c
	var e := Ensaio.new()
	e.dono = _ator
	e.alvo = _alvo
	_ator.controlador = e
	_ator.add_child(e)


func salvar() -> void:
	if Sessao.oficina:
		var x := Jornada.guardar_magia(ed.magia.name, ed.magia.recipe)
		ed.salvo = x == ""
		avisar("Magia no livro. Equipe na Mochila." if x == "" else x, x != "")
		return
	var e := ed.salvar()
	avisar("Magia salva. Escolha em Nova partida, no botão Magias." if e.is_empty() else "Não foi salva: " + e[0], not e.is_empty())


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
		if Sessao.oficina:
			get_tree().change_scene_to_file("res://scenes/Mundo.tscn")
		Sessao.magia = null
	ed.salvo = true
