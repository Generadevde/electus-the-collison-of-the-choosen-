extends Control
## Tela do mundo: mapa de regiões à esquerda, a região escolhida à direita e os painéis dos lugares.

const CINZA := Color(0.65, 0.72, 0.74)
const OURO := Color(0.98, 0.82, 0.42)
const LUGARES := {"cidade": "Cidade", "laboratorio": "Laboratório de magia", "acampamento": "Acampamento", "estadio": "Estádio", "covil": "Covil do chefe", "ruinas": "Ruínas"}
const TEXTOS := {"cidade": "mercado, escola, ferreiro, taverna e missões", "laboratorio": "peças de magia mais baratas", "acampamento": "descanso grátis e saqueadores por perto", "estadio": "torneio de três lutas",
	"covil": "o guardião da região", "ruinas": "saqueadores e algumas moedas"}

var mapa: MapaMundo
var _topo: HBoxContainer
var _lado: VBoxContainer
var _janela: Control
var recado := ""
var embutido := false        ## dentro de uma região: só as janelas, sem o mapa
var pode_fechar := true
signal fechou
var _escolha := {}
var _comeco := {"nome": "", "modelo": "cavaleiro", "semente": 0, "kit": 0, "tamanho": 1}


func _ready() -> void:
	if embutido:
		set_anchors_preset(PRESET_FULL_RECT)
		theme = Estilo.tema()
		return
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sessao.volta = ""
	Sessao.oficina = false
	Sessao.no_salao = false
	Dados.recarregar()
	set_anchors_preset(PRESET_FULL_RECT)
	theme = Estilo.tema()
	var f := ColorRect.new()
	f.color = Color("#18303f")
	f.set_anchors_preset(PRESET_FULL_RECT)
	add_child(f)
	if Jornada.d.is_empty() and not Jornada.carregar():
		comeco()
	elif Jornada.d.get("na_regiao", false):
		entrar()
	else:
		montar()
	Fotografo.se_pedido(self, Opcoes.ler())


func _rotulo(t: String, tam := 18, cor := Color.WHITE) -> Label:
	var l := Estilo.rotulo(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# --- Começo ---

func comeco() -> void:
	_fechar()
	if _comeco.semente == 0:
		_comeco.semente = randi() % 1000000 + 1
	var kits := Jornada.ofertas(_comeco.semente, _comeco.tamanho)
	var mg: Dictionary = Dados.catalogo.dados.magic
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.add_child(Estilo.rotulo("Uma nova jornada", 38))
	v.add_child(_rotulo("Escolha com que peças de magia você começa. O resto do mundo ensina as outras.", 19, CINZA))
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 14)
	for i in kits.size():
		var k: Dictionary = kits[i]
		var sim: bool = _comeco.kit == i
		var cor := Color(Magia.achar(mg, "elements", k.elements[0]).color)
		var b := VBoxContainer.new()
		b.add_theme_constant_override("separation", 8)
		b.custom_minimum_size.x = 330
		var g := GridContainer.new()
		g.columns = 3
		for e in k.elements:
			var x := Magia.achar(mg, "elements", e)
			g.add_child(GlifoMagia.Botao.novo(x.name, x.text, Color(x.color), sim, func(t, c, r): GlifoMagia.elemento(t, e.trim_prefix("element."), c, r, Color(x.color)), _escolher_kit.bind(i), Vector2(98, 84)))
		g.add_child(GlifoMagia.Botao.novo(Jornada.nome_peca("touches", k.touches[0]), Magia.achar(mg, "touches", k.touches[0]).text, cor, sim, func(t, c, r): t.draw_string(get_theme_default_font(), c + Vector2(-r * 0.35, r * 0.5), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, cor), _escolher_kit.bind(i), Vector2(98, 84)))
		for fo in k.forms:
			var x := Magia.achar(mg, "forms", fo)
			g.add_child(GlifoMagia.Botao.novo(x.name, x.text, cor, sim, func(t, c, r): GlifoMagia.forma(t, x.operation, c, r, cor), _escolher_kit.bind(i), Vector2(98, 84)))
		b.add_child(g)
		var nomes := []
		for j in k.forms.size():
			nomes.append(Jornada.nome_da({"element": k.elements[j % 2], "form": k.forms[j]}))
		b.add_child(_rotulo("Magias: " + ", ".join(nomes), 16, CINZA))
		var casa := Jornada.celula(k.cell, _comeco.tamanho)
		b.add_child(_rotulo("Arma: %s\nComeça em %s, região de tema %s." % [Dados.catalogo.item(k.weapon).name, casa.name, Jornada.nome_tema(Jornada.tema(casa)).to_lower()], 16, CINZA))
		b.add_child(Estilo.principal("Escolhido", _escolher_kit.bind(i)) if sim else Estilo.botao("Escolher", _escolher_kit.bind(i)))
		var p := Estilo.painel([b])
		p.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.08, 0.11, 0.13, 0.95), cor if sim else Color(0.25, 0.3, 0.33), 2, 10, 14))
		l.add_child(p)
	v.add_child(l)
	var q := HBoxContainer.new()
	q.add_theme_constant_override("separation", 14)
	var n := LineEdit.new()
	n.placeholder_text = "Seu nome"
	n.text = _comeco.nome
	n.max_length = 18
	n.custom_minimum_size.x = 260
	n.text_changed.connect(func(t): _comeco.nome = t)
	q.add_child(n)
	var es := Estilo.escolha("Personagem", Jornada.regras().start.models.map(func(m): return [String(m).capitalize(), m]), _comeco.modelo, func(m): _comeco.modelo = m)
	es.size_flags_horizontal = SIZE_EXPAND_FILL
	q.add_child(es)
	v.add_child(q)
	var ts := HBoxContainer.new()
	ts.add_theme_constant_override("separation", 10)
	var rt := Estilo.rotulo("Tamanho do mundo", 20, Color(0.75, 0.8, 0.82))
	rt.custom_minimum_size.x = 190
	ts.add_child(rt)
	for i in Jornada.regras().sizes.size():
		var z: Dictionary = Jornada.regras().sizes[i]
		var acao := func(): _comeco.tamanho = i; comeco.call_deferred()
		var t := "%s\n%d regiões" % [z.name, z.cells]
		var bz: Button = Estilo.principal(t, acao) if _comeco.tamanho == i else Estilo.botao(t, acao)
		bz.size_flags_horizontal = SIZE_EXPAND_FILL
		ts.add_child(bz)
	v.add_child(ts)
	var bs := HBoxContainer.new()
	bs.add_theme_constant_override("separation", 14)
	bs.add_child(Estilo.botao("Voltar ao menu", _menu, 220))
	var ir := Estilo.principal("Começar a jornada", func():
		Jornada.comecar(kits[_comeco.kit], _comeco.nome, _comeco.modelo, _comeco.semente, _comeco.tamanho)
		montar(), 300)
	ir.size_flags_horizontal = SIZE_EXPAND_FILL
	bs.add_child(ir)
	v.add_child(bs)
	_por_janela(v, false)


func _escolher_kit(i: int) -> void:
	_comeco.kit = i
	comeco.call_deferred()


# --- Tela principal ---

## Anda pela região onde o jogador está.
func entrar() -> void:
	var r := Jornada.preparar_regiao()
	if r.has("erro"):
		recado = r.erro
		Jornada.d.na_regiao = false
		montar()
		return
	Dados.catalogo = r.catalogo
	Sessao.config = r.config
	Sessao.volta = "res://scenes/Mundo.tscn"
	_abrir("%s…" % Jornada.aqui().name, Jornada.bioma(Jornada.aqui()).name, [], false)
	var arvore := get_tree()
	for i in 3:
		await arvore.process_frame
	if not is_inside_tree():  # dois cliques seguidos: a primeira troca de cena já aconteceu
		return
	arvore.paused = false
	arvore.change_scene_to_file("res://scenes/Main.tscn")


func montar() -> void:
	_fechar()
	if embutido:
		fechou.emit()
		return
	if mapa == null:
		mapa = MapaMundo.new()
		mapa.position = Vector2(20, 74)
		add_child(mapa)
		mapa.enquadrar()
		mapa.clicada.connect(func(c): _escolha = c; atualizar())
		_topo = HBoxContainer.new()
		_topo.add_theme_constant_override("separation", 26)
		var p := Estilo.painel([_topo])
		p.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
		add_child(p)
		_lado = VBoxContainer.new()
		_lado.add_theme_constant_override("separation", 9)
		_lado.custom_minimum_size = Vector2(430, 0)
		var q := Estilo.painel([_lado])
		q.mouse_filter = MOUSE_FILTER_STOP
		q.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 24)
		q.offset_top = 84
		q.grow_horizontal = GROW_DIRECTION_BEGIN
		add_child(q)
	_escolha = Jornada.aqui()
	atualizar()
	if not Jornada.d.evento.is_empty():
		_evento()


func atualizar() -> void:
	if embutido:
		_fechar()
		fechou.emit()
		return
	var d := Jornada.d
	mapa.escolhida = _escolha
	mapa.queue_redraw()
	for n in _topo.get_children() + _lado.get_children():
		n.queue_free()
	var nome := Estilo.rotulo("%s  ·  dia %d" % [d.nome, d.dia], 24)
	nome.size_flags_horizontal = SIZE_EXPAND_FILL
	_topo.add_child(nome)
	_topo.add_child(Estilo.rotulo("Vida %d" % d.vida, 22, Color(0.5, 0.92, 0.55) if d.vida > 50 else Color(1, 0.55, 0.45)))
	_topo.add_child(Estilo.rotulo("%d moedas" % d.moedas, 22, OURO))
	var n := Jornada.nivel_fama()
	var rk: Array = Jornada.regras().ranks
	_topo.add_child(Estilo.rotulo("Fama: %s  (%d%s)" % [Jornada.posto(), d.fama, " de %d" % rk[n + 1][0] if n + 1 < rk.size() else ""], 22, Color(0.5, 0.83, 1.0)))
	_topo.add_child(Estilo.botao("Mochila", mochila))
	_topo.add_child(Estilo.botao("Menu", _menu))
	var c := _escolha
	if not Jornada.vista(c.pos):
		_lado.add_child(_rotulo("Terra desconhecida", 28))
		_lado.add_child(_rotulo("Chegue a uma região vizinha ou ouça boatos numa taverna.", 18, CINZA))
		_mostrarrecado()
		return
	var b := Jornada.bioma(c)
	var el := Magia.achar(Dados.catalogo.dados.magic, "elements", b.element)
	_lado.add_child(_rotulo(c.name, 29))
	_lado.add_child(_rotulo("%s  ·  %s  ·  ensina %s" % [b.name, Jornada.nome_tema(b.theme), el.name], 18, Color(el.color).lightened(0.2)))
	var estou: bool = Jornada.chave(c.pos) == Jornada.chave(d.pos)
	if not estou:
		for l in c.places:
			_linha(l, LUGARES[l], TEXTOS[l], Callable())
		var e := Jornada.pode_ir(c.pos)
		if e == "":
			_lado.add_child(Estilo.principal("Viajar para cá", func():
				var vistos: int = Jornada.d.vistos.size()
				var feitas: int = Jornada.d.missoes.filter(func(x): return x.feito >= x.total).size()
				recado = Jornada.viajar(c.pos)
				var som := "viajar"
				if recado != "":
					som = "erro"
				elif Jornada.d.missoes.filter(func(x): return x.feito >= x.total).size() > feitas:
					som = "missao"
				elif Jornada.d.vistos.size() > vistos:
					som = "descoberta"
				Sons.interface(som)
				montar()))
		else:
			_lado.add_child(_rotulo(e, 18, Color(1, 0.75, 0.5)))
	else:
		_lado.add_child(Estilo.principal("Andar pela região", entrar))
		_lado.add_child(_rotulo("ou resolva tudo por aqui:", 16, CINZA))
		for l in c.places:
			match l:
				"cidade":
					_linha("mercado", "Mercado", "armas e poções; muda todo dia", mercado)
					_linha("laboratorio", "Escola de magia", "aprender peças e montar magias", escola)
					_linha("ferreiro", "Ferreiro", "criar, editar, comprar e vender armas e armaduras", ferreiro)
					_linha("taverna", "Taverna", "descansar, boatos e aliado", taverna)
					_linha("salao", "Salão de partidas", "Battle Royale, duelo, equipes e mais", salao)
					_linha("missoes", "Quadro de missões", "trabalhos que pagam bem", missoes)
				"laboratorio" when not c.places.has("cidade"):
					_linha(l, LUGARES[l], TEXTOS[l], escola)
				"acampamento":
					_linha(l, "Descansar no acampamento", "grátis: +%d de vida e passa o dia" % Jornada.regras().camp_rest, func(): _fazer(Jornada.descansar(), "Um novo dia."))
					_luta_linha("ruinas", "Caçar saqueadores", "bandits")
				"ruinas":
					_luta_linha(l, "Explorar as ruínas", "bandits")
				"estadio":
					_linha(l, "Estádio", "torneio de três lutas", estadio)
				"covil":
					_luta_linha(l, Jornada.regras().boss.names[b.id], "boss", "chefe vencido; dá para enfrentar de novo" if d.chefes.has(Jornada.chave(c.pos)) else "")
	for r in Jornada.rivais_em(c.pos):
		if estou:
			var bt := Estilo.botao("%s está aqui — falar" % r.name, encontro.bind(r))
			bt.add_theme_color_override("font_color", Color(1, 0.82, 0.55))
			_lado.add_child(bt)
		else:
			_lado.add_child(_rotulo("%s foi visto por aqui." % r.name, 17, Color(1, 0.82, 0.55)))
	for m in d.missoes:
		_lado.add_child(_rotulo("Missão: %s (%d/%d)" % [m.texto, m.feito, m.total], 15, Color(0.7, 0.9, 1.0)))
	_mostrarrecado()


func _mostrarrecado() -> void:
	if recado != "":
		_lado.add_child(_rotulo(recado, 18, OURO))
		recado = ""


func _fazer(erro: String, certo := "") -> void:
	Sons.interface("erro" if erro != "" else "confirmar", -3.0)
	recado = erro if erro != "" else certo
	atualizar.call_deferred()


## Linha de lugar com desenho. Sem ação, só informa.
func _linha(icone: String, titulo: String, texto: String, acao: Callable, onde: Node = null) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(430, 60)
	b.disabled = not acao.is_valid()
	b.add_theme_stylebox_override("disabled", Estilo.caixa(Color(0.09, 0.12, 0.14, 0.7)))
	b.draw.connect(func():
		MapaMundo.lugar(b, icone, Vector2(34, 32), 16)
		var f := b.get_theme_default_font()
		b.draw_string(f, Vector2(70, 26), titulo, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 80, 19, Color.WHITE)
		b.draw_string(f, Vector2(70, 48), texto, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 80, 15, CINZA))
	if acao.is_valid():
		b.pressed.connect(func(): Sons.interface("clique", -4.0))
		b.pressed.connect(acao)
	(onde if onde else _lado).add_child(b)


## Janelas do acampamento e do covil, usadas dentro da região.
func acampamento() -> void:
	_abrir("Acampamento", "O fogo está aceso e há lugar para mais um.", [_oferta("Descansar", "+%d de vida. Passa o dia: lojas, missões e rivais mudam." % Jornada.regras().camp_rest, "Grátis", func(): _refazer(Jornada.descansar(), "Um novo dia.", acampamento))])


func covil() -> void:
	var c := Jornada.aqui()
	var p := Jornada.premio("boss", Jornada.nivel_aqui())
	_abrir(Jornada.regras().boss.names[c.biome], "Já foi vencido uma vez, mas voltou a se erguer." if Jornada.d.chefes.has(Jornada.chave(c.pos)) else "Quem vencer aprende duas peças de magia.", [_oferta("Enfrentar", "Primeiro os guardas, depois ele.", "+%d moedas" % p.moedas, lutar.bind("boss"))])


func _luta_linha(icone: String, titulo: String, tipo: String, texto := "") -> void:
	if tipo == "bandits" and Jornada.limpo(Jornada.d.pos):
		_linha(icone, titulo, "nada por hoje; volte amanhã", Callable())
		return
	var p := Jornada.premio(tipo, Jornada.nivel_aqui())
	_linha(icone, titulo, texto if texto != "" else "vale %d moedas e %d de fama" % [p.moedas, p.fama], lutar.bind(tipo))


# --- Janelas ---

func _por_janela(v: Control, com_fundo := true) -> void:
	_fechar()
	_janela = Control.new()
	_janela.set_anchors_preset(PRESET_FULL_RECT)
	if com_fundo:
		var f := ColorRect.new()
		f.color = Color(0, 0, 0, 0.55)
		f.set_anchors_preset(PRESET_FULL_RECT)
		_janela.add_child(f)
	var m := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 16)
	m.add_child(v)
	var p := Estilo.painel([m])
	p.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.05, 0.07, 0.085, 0.97), Color(0.23, 0.31, 0.33), 1, 12))
	p.mouse_filter = MOUSE_FILTER_STOP
	var meio := CenterContainer.new()
	meio.set_anchors_preset(PRESET_FULL_RECT)
	meio.add_child(p)
	_janela.add_child(meio)
	add_child(_janela)
	Sons.interface("abrir", -4.0)


func _fechar() -> void:
	if _janela:
		_janela.queue_free()
		_janela = null


func _abrir(titulo: String, texto: String, filhos: Array, com_fechar := true) -> void:
	pode_fechar = com_fechar
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 720
	v.add_theme_constant_override("separation", 9)
	var h := HBoxContainer.new()
	var t := Estilo.rotulo(titulo, 32)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(t)
	if not Jornada.d.is_empty():
		h.add_child(Estilo.rotulo("%d moedas" % Jornada.d.moedas, 22, OURO))
	v.add_child(h)
	if texto != "":
		v.add_child(_rotulo(texto, 18, CINZA))
	if recado != "":
		v.add_child(_rotulo(recado, 18, OURO))
		recado = ""
	for f in filhos:
		v.add_child(f)
	if com_fechar:
		v.add_child(Estilo.botao("Fechar", func(): _fechar(); atualizar()))
	_por_janela(v)


## Linha "texto à esquerda, botão à direita".
func _oferta(nome: String, texto: String, botao: String, acao: Callable, pode := true) -> Control:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 12)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_child(Estilo.rotulo(nome, 20))
	if texto != "":
		v.add_child(_rotulo(texto, 15, CINZA))
	l.add_child(v)
	var b := Estilo.botao(botao, acao, 190)
	b.disabled = not pode
	l.add_child(b)
	return l


## Faz e reabre a mesma janela com o recado.
func _refazer(erro: String, certo: String, tela: Callable) -> void:
	Sons.interface("erro" if erro != "" else "moedas" if certo.contains("ompr") or certo.contains("end") else "equipar" if certo.contains("quip") or certo.contains("mpunh") else "confirmar", -3.0)
	recado = erro if erro != "" else certo
	tela.call_deferred()


func mercado() -> void:
	var l := []
	for x in Jornada.mercado():
		var reg: Dictionary = Dados.catalogo.item(x[0])
		var tenho: int = int(Jornada.d.itens.get(x[0], 0)) if x[0].begins_with("item.") else int(Jornada.d.armas.has(x[0]))
		var txt: String = "Dano %d  ·  alcance %.1f m" % [reg.damage, reg.reach_m] if x[0].begins_with("weapon.") else "%s %d  ·  você tem %d" % ["Cura" if reg.effect == "heal" else "Protege", reg.amount, tenho]
		l.append(_oferta(reg.name, txt, "Já tem" if x[0].begins_with("weapon.") and tenho else "%d moedas" % x[1], func(): _refazer(Jornada.comprar(x[0]), "Comprado.", mercado), Jornada.d.moedas >= x[1] and not (x[0].begins_with("weapon.") and tenho)))
	_abrir("Mercado", "O estoque muda a cada dia.", l)


func escola() -> void:
	var l := []
	for x in Jornada.escola():
		var reg := Magia.achar(Dados.catalogo.dados.magic, x[0], x[1])
		var tem := Jornada.tem_peca(x[0], x[1])
		l.append(_oferta("%s: %s" % [Jornada.GRUPOS[x[0]], reg.name], reg.text, "Já conhece" if tem else "%d moedas" % x[2], func(): _refazer(Jornada.comprar_peca(x[0], x[1]), "Aprendeu %s." % reg.name, escola), not tem and Jornada.d.moedas >= x[2]))
	l.append(Estilo.principal("Montar uma magia com as minhas peças", oficina))
	_abrir("Escola de magia", "O elemento da região sai mais barato. As outras lições mudam todo dia.", l)


func oficina() -> void:
	Sessao.oficina = true
	Sessao.magia = EdicaoMagia.por_receita()
	var p: Dictionary = Jornada.d.pecas
	Sessao.magia.receita("element", p.elements[0])
	Sessao.magia.receita("form", p.forms[0])
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/EditorMagia.tscn")


func ferreiro() -> void:
	var p := Jornada.preco_armadura()
	var passo := int(Jornada.regras().prices.armor_step)
	var l := [_oferta("Reforçar a proteção", "Você entra em cada luta com %d de proteção%s." % [int(Jornada.d.armadura) * passo, "" if p == 0 else "; passaria a %d" % ((int(Jornada.d.armadura) + 1) * passo)], "No máximo" if p == 0 else "%d moedas" % p, func(): _refazer(Jornada.reforcar(), "Proteção reforçada.", ferreiro), p > 0 and Jornada.d.moedas >= p)]
	l.push_front(Estilo.principal("Abrir a forja: criar, editar e comprar peças", forja))
	for a in Jornada.d.armas.filter(func(x): return not x.begins_with("weapon.forja_")):
		l.append(_oferta("Vender: " + Dados.catalogo.item(a).name, "", "+%d moedas" % Jornada.preco_venda(a), func(): _refazer(Jornada.vender_arma(a), "Vendida.", ferreiro), Jornada.d.armas.size() > 1))
	_abrir("Ferreiro", "Na forja, cada peça é montada com componentes das marcas que você descobriu.", l)


func forja() -> void:
	pode_fechar = true
	var b := Bancada.new()
	b.fechou.connect(func(): ferreiro.call_deferred())
	_por_janela(b)


func taverna() -> void:
	var p: Dictionary = Jornada.regras().prices
	var m: int = int(Jornada.d.moedas)
	_abrir("Taverna", "", [
		_oferta("Dormir", "Recupera toda a vida. Passa o dia: lojas, missões e rivais mudam.", "%d moedas" % p.rest, func(): _refazer(Jornada.descansar(), "Você acordou inteiro.", taverna), m >= p.rest),
		_oferta("Ouvir boatos", "Alguém sempre viu uma terra que não está no seu mapa.", "%d moedas" % p.rumor, func():
			var o := []
			var e := Jornada.boato(o)
			_refazer(e, "Falaram de um lugar: %s." % (o[0] if not o.is_empty() else ""), taverna), m >= p.rumor),
		_oferta("Contratar um aliado", "Luta com você contra saqueadores, um chefe ou em dupla. Vale por uma luta.", "Já contratado" if Jornada.d.aliado else "%d moedas" % p.ally, func(): _refazer(Jornada.contratar(), "Alguém se juntou a você.", taverna), m >= p.ally and not Jornada.d.aliado)])


func missoes() -> void:
	var l := []
	for i in Jornada.d.missoes.size():
		var m: Dictionary = Jornada.d.missoes[i]
		var pronta: bool = m.feito >= m.total
		l.append(_oferta(m.texto, "Em andamento: %d de %d  ·  paga %d moedas" % [m.feito, m.total, m.moedas], "Receber" if pronta else "Desistir", func():
			if pronta:
				_refazer(Jornada.receber(i), "+%d moedas." % m.moedas, missoes)
			else:
				Jornada.desistir_missao(i)
				_refazer("", "Missão deixada de lado.", missoes)))
	if not l.is_empty():
		l.append(HSeparator.new())
	for m in Jornada.quadro():
		l.append(_oferta(m.texto, "Paga %d moedas" % m.moedas, "Aceitar", func(): _refazer(Jornada.aceitar(m), "Missão aceita.", missoes)))
	_abrir("Quadro de missões", "Recebe-se o pagamento em qualquer cidade.", l)


## Os modos do jogo, cada um com as suas regras e o equipamento dele. Aqui não se arrisca nada da mochila.
func salao() -> void:
	var l := []
	for m in Dados.catalogo.lista("match_modes") if Dados.catalogo.lista("match_modes").size() > 1 else Catalogo.carregar().lista("match_modes"):
		l.append(_oferta(m.name, m.text, "Jogar", partida_rapida.bind(m.id)))
	l.append(Estilo.botao("Montar a minha partida", montar_partida))
	_abrir("Salão de partidas", "Tema %s. O equipamento é o do modo; perder não custa nada e vencer rende moedas." % Jornada.nome_tema(Jornada.tema()).to_lower(), l)


func partida_rapida(modo: String) -> void:
	var r := Jornada.preparar_salao(modo)
	if r.has("erro"):
		_refazer(r.erro, "", salao)
		return
	_comecar_luta(r, "Preparando a partida…")


func montar_partida() -> void:
	Jornada.salvar()
	get_tree().paused = false
	Sessao.no_salao = true
	Dados.recarregar()  # dentro da região o catálogo em uso é só o daquela região
	get_tree().change_scene_to_file("res://scenes/Menu.tscn")


func estadio() -> void:
	var t: Dictionary = Jornada.d.torneio
	var l := []
	var p := Jornada.premio("tournament", Jornada.nivel_aqui())
	if t.is_empty():
		l.append(_oferta("Entrar no torneio", "Três duelos seguidos, com a vida cheia em cada um. O campeão leva %d moedas ou mais e %d de fama." % [p.moedas, p.fama], "%d moedas" % Jornada.regras().prices.tournament, func(): _refazer(Jornada.entrar_torneio(), "Inscrição feita.", estadio), Jornada.d.moedas >= Jornada.regras().prices.tournament))
	else:
		for i in t.rivais.size():
			var r := Jornada.rival(t.rivais[i])
			l.append(_rotulo("%d. %s%s" % [i + 1, r.name, "  —  vencido" if i < t.fase else "  —  próximo" if i == int(t.fase) else ""], 21, CINZA if i < t.fase else Color.WHITE))
		l.append(Estilo.principal("Lutar", lutar.bind("tournament")))
	_abrir("Estádio", "", l)


func encontro(r: Dictionary) -> void:
	var n := Jornada.nivel_rival(r)
	var h: Dictionary = Jornada.d.rivais.get(r.id, {"vitorias": 0, "derrotas": 0})
	var l := [_rotulo("“%s”" % Jornada.fala(r), 21), _rotulo("Magias: " + ", ".join(r.recipes.map(func(x): return Jornada.nome_da(x))), 17, CINZA), _rotulo("Você venceu %d e perdeu %d contra %s." % [h.derrotas, h.vitorias, r.name], 17, CINZA)]
	for x in [["duel", "Duelo", "Melhor de três rodadas."], ["pairs", "Duplas", "Você e o seu aliado contra dois." if Jornada.d.aliado else "Precisa de um aliado da taverna."], ["together", "Lado a lado", "Você e %s contra saqueadores." % r.name]]:
		var p := Jornada.premio(x[0], n)
		l.append(_oferta(x[1], x[2], "+%d moedas" % p.moedas, lutar.bind(x[0], r.id), x[0] != "pairs" or Jornada.d.aliado))
	_abrir("%s  ·  nível %d" % [r.name, n + 1], "", l)


func _evento() -> void:
	var e: Dictionary = Jornada.d.evento
	var fim := func(aceita: bool, certo: String):
		recado = Jornada.evento(aceita)
		if recado == "":
			recado = certo
		montar()
	match e.tipo:
		"emboscada":
			_abrir("Emboscada!", "Saqueadores fecham a estrada.", [Estilo.principal("Lutar", lutar.bind("bandits")), Estilo.botao("Pagar %d moedas para passar" % mini(int(Jornada.regras().prices.toll), int(Jornada.d.moedas)), fim.bind(false, "Eles deixaram você passar."))], false)
		"mercador":
			var nome := Jornada.nome_peca(e.grupo, e.id)
			_abrir("Mercador raro", "“Isto você não acha na escola por esse preço.”", [_oferta("%s: %s" % [Jornada.GRUPOS[e.grupo], nome], Magia.achar(Dados.catalogo.dados.magic, e.grupo, e.id).text, "%d moedas" % e.preco, fim.bind(true, "Aprendeu %s." % nome), Jornada.d.moedas >= e.preco), Estilo.botao("Seguir viagem", fim.bind(false, ""))], false)
		"bau":
			_abrir("Um baú esquecido", "Dentro dele há %d moedas." % e.moedas, [Estilo.principal("Pegar", fim.bind(true, "+%d moedas." % e.moedas))], false)


func mochila() -> void:
	var d := Jornada.d
	var l := []
	var ops := []
	for i in d.magias.size():
		ops.append([d.magias[i].nome, i])
	for k in 3:
		l.append(Estilo.escolha("Magia %s" % ["Q", "F", "G"][k], ops, int(d.equipadas[k]), func(i): Jornada.equipar(k, i); mochila.call_deferred()))
	var soltas := ops.filter(func(x): return not d.equipadas.any(func(y): return int(y) == x[1]))
	if not soltas.is_empty():
		l.append(_rotulo("Guardadas: " + ", ".join(soltas.map(func(x): return x[0])), 15, CINZA))
		if d.magias.size() >= int(Jornada.regras().max_spells):
			l.append(Estilo.botao("Esquecer " + soltas[0][0], func(): _refazer(Jornada.esquecer(soltas[0][1]), "Esquecida.", mochila)))
	l.append(Estilo.botao("Montar uma magia", oficina))
	l.append(HSeparator.new())
	var armas := HFlowContainer.new()
	armas.add_child(Estilo.rotulo("Armas (até duas):", 18, CINZA))
	for a in d.armas:
		armas.add_child(Estilo.marcar(Jornada.arma(a).name + ("" if Jornada.arma_serve(a) else " (outro tema)"), d.empunhadas.has(a), func(_x): Jornada.empunhar(a); mochila.call_deferred()))
	l.append(armas)
	var traje := HFlowContainer.new()
	traje.add_child(Estilo.rotulo("Vestir:", 18, CINZA))
	for it in d.forjados:
		if not Forja.e_arma(it):
			var cb := Estilo.marcar(it.name + ("" if Ferraria.serve(it, Jornada.tema()) else " (outro tema)"), Ferraria.vestido(it), func(_x): Ferraria.alternar_vestido(it); mochila.call_deferred())
			cb.tooltip_text = "\n".join(Forja.ficha(it, Dados.catalogo.dados))
			cb.add_theme_color_override("font_color", Color(Forja.raridade(it.rarity).color))
			traje.add_child(cb)
	if traje.get_child_count() > 1:
		l.append(traje)
	else:
		traje.free()
	l.append(_oferta("Poções de cura: %d   ·   Cristais de proteção: %d" % [d.itens.get("item.pocao", 0), d.itens.get("item.cristal", 0)], "Na luta, use com 3 e 4.", "Beber poção", func(): _refazer(Jornada.beber(), "Vida: %d." % Jornada.d.vida, mochila), d.itens.get("item.pocao", 0) > 0 and d.vida < 100))
	for g in Jornada.GRUPOS:
		l.append(_rotulo("%ss: %s" % [Jornada.GRUPOS[g], ", ".join(d.pecas[g].map(func(x): return Jornada.nome_peca(g, x)))], 16, CINZA))
	_abrir("Mochila", "", l)


func lutar(tipo: String, alvo := "") -> void:
	var r := Jornada.preparar_luta(tipo, alvo)
	if r.has("erro"):
		recado = r.erro
		_fechar()
		atualizar()
		return
	_comecar_luta(r, "Preparando a luta…")


func _comecar_luta(r: Dictionary, texto: String) -> void:
	Dados.catalogo = r.catalogo
	Sessao.config = r.config
	Sessao.volta = "res://scenes/Mundo.tscn"
	_abrir(texto, "", [], false)
	var arvore := get_tree()
	for i in 3:
		await arvore.process_frame
	if not is_inside_tree():  # dois cliques seguidos: a primeira troca de cena já aconteceu
		return
	arvore.paused = false
	arvore.change_scene_to_file("res://scenes/Main.tscn")


func _menu() -> void:
	Jornada.salvar()
	get_tree().change_scene_to_file("res://scenes/Menu.tscn")
