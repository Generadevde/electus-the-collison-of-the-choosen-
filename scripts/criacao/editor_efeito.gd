extends EditorBase
## Editor de efeitos visuais: base, cor, tamanho e duração, com repetição contínua no palco.

var ed: EdicaoEfeito


func _ready() -> void:
	if Sessao.efeito == null:
		Sessao.efeito = EdicaoEfeito.novo("Meu efeito")
	ed = Sessao.efeito
	montar_palco()
	var v := coluna("Editor de efeitos visuais")
	v.add_child(Estilo.escolha("Base", EdicaoEfeito.BASES, ed.fx.base, func(x): ed.definir("base", x); _relogio = 99.0))
	v.add_child(cores(func(c): ed.definir("color", c); _relogio = 99.0))
	v.add_child(Estilo.deslizador("Tamanho", 0.4, 2.5, 0.1, ed.fx.size, func(x): ed.definir("size", x), "%.1f×"))
	v.add_child(Estilo.deslizador("Duração", 0.3, 3.0, 0.1, ed.fx.duration, func(x): ed.definir("duration", x), "%.1f×"))
	var t := Estilo.rotulo("O efeito muda só a aparência. Escolha-o no editor de magias ou no de armas.", 17, Color(0.65, 0.72, 0.74))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	fixar(Estilo.painel([v]), Control.PRESET_TOP_LEFT)
	rodape(ed.fx.name, ed.renomear, [Estilo.botao("Sair", _sair, 100), Estilo.principal("Salvar", salvar, 160)])
	Fotografo.se_pedido(self, Opcoes.ler())


func _process(d: float) -> void:
	_relogio += d
	if _relogio < 1.2 + ed.fx.duration * 0.6 or boneco == null:
		return
	_relogio = 0.0
	demonstrar(ed.fx.base, Color(ed.fx.color), ed.fx.size, ed.fx.duration, 2.0, {"model": "cajado", "color": ed.fx.color} if ed.fx.base == "projetil" else {})


func salvar() -> void:
	var e := ed.salvar()
	avisar("Efeito salvo" if e.is_empty() else "Não foi salvo: " + e[0], not e.is_empty())


func _sair() -> void:
	if sair(ed.salvo):
		Sessao.efeito = null
	ed.salvo = true
