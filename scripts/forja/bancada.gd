class_name Bancada
extends VBoxContainer
## A forja: montar, editar, comprar e desmontar peças. Na jornada vale o que o jogador conhece e as moedas dele;
## com `livre`, no menu, tudo está liberado e as peças ficam em user://forja.json.

signal fechou
signal testar(item: Dictionary)

const CINZA := Color(0.65, 0.72, 0.74)
const OURO := Color(0.98, 0.82, 0.42)
const ABAS := [["minhas", "Minhas peças"], ["criar", "Criar"], ["loja", "Peças à venda"], ["projetos", "Projetos"]]

var livre := false
var aba := "criar"
var tema := "theme.medieval"
var it := {}                 ## peça na bancada
var recado := ""
var _r := RandomNumberGenerator.new()
var _rolagem := 0


func _ready() -> void:
	_r.randomize()
	if not livre:
		tema = Jornada.tema()
		Ferraria.completar()
	if it.is_empty():
		_nova(Forja.familias(tema)[0].id)
	atualizar()


func _cat() -> Dictionary:
	return Dados.catalogo.dados


func _opcoes(encaixe: String) -> Array:
	var l := Forja.componentes(encaixe, tema)
	if livre:
		return l
	var antes: Dictionary = Ferraria.item(it.get("uid", "")).get("parts", {})
	return l.filter(func(c): return Ferraria.conhece(encaixe, c) or antes.get(encaixe, "") == c)


func _sabidas(grupo: String) -> Array:
	var antes := Ferraria.item(it.uid) if not livre else {}
	return Forja.habilidades(grupo, Forja.familia(it.family)).filter(func(h): return livre or Ferraria.sabe(h.id) or h.id in [antes.get("passive", ""), antes.get("active", "")])


func _nova(familia: String) -> void:
	it = Forja.sortear(_r, tema, {"family": familia, "rarity": "comum"})
	it.mods = []
	_so_conhecidas()


func _so_conhecidas() -> void:
	if not livre:
		for s in it.parts:
			var l := Ferraria.conhecidos(s, tema)
			it.parts[s] = l[_r.randi() % l.size()]
	it.name = Forja.nome(it)


func _mudar(acao: Callable) -> void:
	acao.call()
	it.name = Forja.nome(it)
	atualizar.call_deferred()


func _raridade(id: String) -> void:
	it.rarity = id
	it.mods = it.get("mods", []).slice(0, Forja.encaixes(it))
	var r := Forja.raridade(id)
	for x in [["passive", "passives"], ["active", "actives"]]:
		if r[x[0]] == 0:
			it[x[0]] = ""
		elif it[x[0]] == "":
			var l := _sabidas(x[1])
			it[x[0]] = l[0].id if not l.is_empty() else ""


func _rotulo(t: String, tam := 16, cor := Color.WHITE) -> Label:
	var l := Estilo.rotulo(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _imagem(i: Dictionary, tam: Vector2) -> TextureRect:
	var x := TextureRect.new()
	x.texture = ForjaVisual.icone(i)
	x.custom_minimum_size = tam
	x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	x.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return x


func atualizar() -> void:
	for n in get_children():
		if n is ScrollContainer:
			_rolagem = n.scroll_vertical
		remove_child(n)
		n.queue_free()
	add_theme_constant_override("separation", 10)
	custom_minimum_size = Vector2(1240, 700)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(Estilo.rotulo("Forja", 32))
	for a in ABAS:
		if livre and a[0] in ["loja", "projetos"]:
			continue
		var ir := func(): aba = a[0]; _rolagem = 0; atualizar.call_deferred()
		h.add_child(Estilo.principal(a[1], ir) if aba == a[0] else Estilo.botao(a[1], ir))
	var vao := Control.new()
	vao.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(vao)
	if not livre:
		h.add_child(Estilo.rotulo("%d moedas" % Jornada.d.moedas, 22, OURO))
	h.add_child(Estilo.botao("Fechar", func(): fechou.emit()))
	add_child(h)
	var dica := {"criar": "Escolha o tipo e troque cada componente. Cada marca puxa para um lado.", "minhas": "Desmontar destrói a peça e ensina os componentes dela.", "loja": "O estoque muda a cada dia e em cada cidade.", "projetos": "Um projeto ensina um componente, um módulo ou uma habilidade para sempre."}
	var txt: String = dica[aba]
	if not livre and aba in ["criar", "projetos"]:
		var q := Ferraria.descobertas(tema)
		txt += "  Você conhece %d de %d componentes do tema %s." % [q[0], q[1], Jornada.nome_tema(tema).to_lower()]
	add_child(_rotulo(recado if recado != "" else txt, 17, OURO if recado != "" else CINZA))
	recado = ""
	match aba:
		"criar": _tela_criar()
		"minhas": _tela_lista(Forja.minhas() if livre else Jornada.d.forjados)
		"loja": _tela_loja()
		"projetos": _tela_projetos()


# --- Criar e editar ---

func _tela_criar() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(h)
	var editando := not (Ferraria.item(it.uid) if not livre else Forja.minha(it.uid)).is_empty()
	# Tipo
	var tipos := VBoxContainer.new()
	tipos.custom_minimum_size.x = 190
	h.add_child(tipos)
	if livre:
		var temas := get_child(0)
		for t in ["theme.medieval", "theme.contemporaneo", "theme.futurista"]:
			var b := Estilo.botao(Dados.catalogo.item(t).name, func(): tema = t; _nova(Forja.familias(t)[0].id); atualizar.call_deferred())
			b.disabled = t == tema
			temas.add_child(b)
			temas.move_child(b, temas.get_child_count() - 2)
	for f in Forja.familias(tema):
		var ir := func(): _nova(f.id); atualizar.call_deferred()
		var b := Estilo.principal(f.name, ir) if f.id == it.family else Estilo.botao(f.name, ir)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tipos.add_child(b)
	# Componentes
	var meio := VBoxContainer.new()
	meio.add_theme_constant_override("separation", 7)
	meio.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(meio)
	for s in Forja.familia(it.family).slots:
		meio.add_child(_linha_componente(s))
	var rs := HBoxContainer.new()
	for r in Forja.dados().rarities:
		var b := Estilo.botao(r.name, func(): _mudar(_raridade.bind(r.id)))
		b.add_theme_color_override("font_color", Color(r.color))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		if r.id == it.rarity:
			b.add_theme_stylebox_override("normal", Estilo.caixa(Color(0.12, 0.17, 0.2), Color(r.color), 2))
		if not livre and Jornada.nivel_fama() < int(r.fame) and Ferraria.item(it.uid).get("rarity", "") != r.id:
			b.disabled = true
			b.tooltip_text = "Pede fama: %s." % Jornada.regras().ranks[int(r.fame)][1]
		rs.add_child(b)
	meio.add_child(rs)
	for x in [["passive", "passives", "Passiva"], ["active", "actives", "Ativa"]]:
		if Forja.raridade(it.rarity)[x[0]] > 0:
			var l := _sabidas(x[1])
			if l.is_empty():
				meio.add_child(_rotulo("%s: você ainda não conhece nenhuma. Compre um projeto ou desmonte uma peça que tenha." % x[2], 16, Color(1, 0.7, 0.5)))
			else:
				meio.add_child(Estilo.escolha(x[2], l.map(func(a): return [a.name, a.id]), it[x[0]], func(v): _mudar(func(): it[x[0]] = v)))
	# Módulos: um por encaixe; a raridade diz quantos cabem.
	var postos: Array = it.get("mods", [])
	var antes_m: Array = (Ferraria.item(it.uid) if not livre else {}).get("mods", [])
	for k in Forja.encaixes(it):
		var atual: String = postos[k] if k < postos.size() else ""
		var ops := [["Vazio", ""]]
		for m in Forja.modulos_para(Forja.familia(it.family)):
			var outro: bool = postos.has(m.id) and m.id != atual
			var el_dobrado: bool = m.has("element") and postos.any(func(x): return x != atual and Forja.achar("modules", x).has("element"))
			if (livre or Ferraria.tem_modulo(m.id) or antes_m.has(m.id)) and not outro and not el_dobrado:
				ops.append([m.name, m.id])
		var linha := Estilo.escolha("Módulo %d" % (k + 1), ops, atual, func(v): _mudar(func():
			var l: Array = it.get("mods", []).duplicate()
			if k < l.size():
				l[k] = v
			else:
				l.append(v)
			it.mods = l.filter(func(x): return x != "")))
		linha.tooltip_text = Forja.achar("modules", atual).get("text", "Compre projetos de módulo na ferraria ou desmonte uma arma que tenha um.")
		meio.add_child(linha)
	if Forja.encaixes(it) > 0 and not livre and Jornada.d.get("modulos", []).is_empty():
		meio.add_child(_rotulo("Módulos: você ainda não tem nenhum projeto. A aba Projetos vende.", 15, CINZA))
	# Resultado
	var lado := VBoxContainer.new()
	lado.custom_minimum_size.x = 350
	lado.add_theme_constant_override("separation", 7)
	h.add_child(lado)
	lado.add_child(_imagem(it, Vector2(350, 230)))
	lado.add_child(_rotulo(it.name, 23, Color(Forja.raridade(it.rarity).color)))
	for t in Forja.ficha(it, _cat()):
		lado.add_child(_rotulo(t, 16, Color(0.85, 0.9, 0.92)))
	var vao := Control.new()
	vao.size_flags_vertical = SIZE_EXPAND_FILL
	lado.add_child(vao)
	var sorteia := Estilo.botao("Sortear outra combinação", func():
		if editando:
			for s in it.parts:
				var l := _opcoes(s)
				it.parts[s] = l[_r.randi() % l.size()]
			it.name = Forja.nome(it)
		else:
			var rar: String = it.rarity
			_nova(it.family)
			_raridade(rar)
			it.name = Forja.nome(it)
		atualizar.call_deferred())
	lado.add_child(sorteia)
	if livre:
		lado.add_child(Estilo.botao("Testar", func(): testar.emit(it)))
		lado.add_child(Estilo.principal("Salvar", func():
			Forja.guardar_minha(it)
			recado = "Salva. As suas armas aparecem no chão das partidas com saque."
			atualizar.call_deferred()))
		return
	var erro := Ferraria.impede(it)
	var custo := Ferraria.custo(it)
	if erro != "":
		lado.add_child(_rotulo(erro, 16, Color(1, 0.7, 0.5)))
	var b := Estilo.principal("%s  ·  %d moedas" % ["Aplicar mudanças" if editando else "Forjar", custo], func():
		var e := Ferraria.forjar(it)
		recado = e if e != "" else "%s está na sua mochila." % it.name
		if e != "":
			Sons.interface("erro")
		if e == "":
			Sons.interface("forjar")
			it = it.duplicate(true)
			if not editando:
				it.uid = "%08x" % _r.randi()
			aba = "minhas"
		atualizar.call_deferred())
	b.disabled = erro != "" or Jornada.d.moedas < custo or editando and custo == 0
	lado.add_child(b)


func _linha_componente(s: String) -> Control:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 8)
	var r := Estilo.rotulo(Forja.dados().slots[s], 18, CINZA)
	r.custom_minimum_size.x = 130
	l.add_child(r)
	var ops := _opcoes(s)
	var i := maxi(ops.find(it.parts[s]), 0)
	var por := func(k: int): _mudar(func(): it.parts[s] = ops[posmod(k, ops.size())])
	var a := Estilo.botao("‹", por.bind(i - 1))
	a.disabled = ops.size() < 2
	l.add_child(a)
	var o := OptionButton.new()
	o.size_flags_horizontal = SIZE_EXPAND_FILL
	o.clip_text = true
	for c in ops:
		var cor := Image.create(14, 14, false, Image.FORMAT_RGBA8)
		cor.fill(Color(Forja.marca(c).colors.a))
		o.add_icon_item(ImageTexture.create_from_image(cor), Forja.nome_componente(s, c))
	o.select(i)
	o.tooltip_text = Forja.marca(it.parts[s]).text if Forja.marca(it.parts[s]).has("text") else ""
	o.item_selected.connect(por)
	l.add_child(o)
	var p := Estilo.botao("›", por.bind(i + 1))
	p.disabled = ops.size() < 2
	l.add_child(p)
	return l


# --- Listas ---

func _rol() -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	s.add_child(v)
	add_child(s)
	s.set_deferred("scroll_vertical", _rolagem)
	return v


func _cartao(i: Dictionary, botoes: Array) -> Control:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 14)
	l.add_child(_imagem(i, Vector2(120, 96)))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 1)
	v.add_child(_rotulo("%s   (%s, %s)" % [i.name, Forja.familia(i.family).name.to_lower(), Forja.raridade(i.rarity).name.to_lower()], 20, Color(Forja.raridade(i.rarity).color)))
	for t in Forja.ficha(i, _cat()):
		v.add_child(_rotulo(t, 15, Color(0.8, 0.86, 0.88)))
	l.add_child(v)
	var b := VBoxContainer.new()
	b.custom_minimum_size.x = 230
	for x in botoes:
		b.add_child(x)
	l.add_child(b)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.08, 0.11, 0.13), Color(Forja.raridade(i.rarity).color, 0.5), 1, 8, 10))
	p.add_child(l)
	return p


func _agir(acao: Callable, certo: String, som := "confirmar") -> void:
	var e: String = acao.call()
	Sons.interface("erro" if e != "" else som)
	recado = e if e != "" else certo
	atualizar.call_deferred()


func _tela_lista(itens: Array) -> void:
	var v := _rol()
	if itens.is_empty():
		v.add_child(_rotulo("Nenhuma peça forjada ainda. Crie uma, compre ou vença lutas: às vezes elas caem.", 19, CINZA))
	for i in itens:
		var bs := []
		if livre or Ferraria.serve(i, tema):
			bs.append(Estilo.botao("Editar", func(): it = i.duplicate(true); tema = "theme." + i.theme; aba = "criar"; atualizar.call_deferred()))
		else:
			bs.append(_rotulo("De outro tema: edite numa cidade de lá.", 14, CINZA))
		if livre:
			bs.append(Estilo.botao("Testar", func(): testar.emit(i)))
			bs.append(Estilo.botao("Apagar", func(): Forja.apagar_minha(i.uid); atualizar.call_deferred()))
		else:
			if Forja.e_arma(i):
				var na_mao: bool = Jornada.d.empunhadas.has(Ferraria.ref(i))
				bs.append(Estilo.botao("Na mão: guardar" if na_mao else "Empunhar", func(): Jornada.empunhar(Ferraria.ref(i)); atualizar.call_deferred()))
			else:
				bs.append(Estilo.botao("Tirar" if Ferraria.vestido(i) else "Vestir", func(): Ferraria.alternar_vestido(i); atualizar.call_deferred()))
			var n := Ferraria.novidades(i)
			var dm := Estilo.botao("Desmontar: %d novidade%s" % [n.size(), "" if n.size() == 1 else "s"], func(): pass)
			dm.tooltip_text = "Ensina: " + ", ".join(n) if not n.is_empty() else "Você já conhece tudo o que há nela."
			dm.pressed.connect(func():
				if dm.text != "Confirmar?":
					dm.text = "Confirmar?"
				else:
					_agir(Ferraria.desmontar.bind(i), "Desmontada. Aprendeu: " + ", ".join(n) if not n.is_empty() else "Desmontada.", "desmontar"))
			bs.append(dm)
			bs.append(Estilo.botao("Vender  ·  +%d" % Ferraria.preco_venda(i), func(): _agir(Ferraria.vender.bind(i), "Vendida.", "moedas")))
		v.add_child(_cartao(i, bs))


func _tela_loja() -> void:
	var v := _rol()
	for i in Ferraria.estoque():
		var b := Estilo.principal("Comprar  ·  %d" % Forja.preco(i), func(): _agir(Ferraria.comprar.bind(i), "Comprada: %s." % i.name, "comprar"))
		b.disabled = Jornada.d.moedas < Forja.preco(i)
		v.add_child(_cartao(i, [b, _rotulo("%d componentes novos" % Ferraria.novidades(i).size(), 15, CINZA)]))


func _tela_projetos() -> void:
	var v := _rol()
	for p in Ferraria.projetos():
		var l := HBoxContainer.new()
		var t := VBoxContainer.new()
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		t.add_child(_rotulo(p.nome, 20))
		if p.tipo == "modulo":
			t.add_child(_rotulo("Módulo de arma. " + Forja.achar("modules", p.id).text, 15, CINZA))
		elif p.tipo == "habilidade":
			var h := Forja.achar("passives", p.id)
			t.add_child(_rotulo(h.text if not h.is_empty() else "Habilidade ativa para peças lendárias; recarga de %d s." % Forja.achar("actives", p.id).cooldown_s, 15, CINZA))
		else:
			t.add_child(_rotulo("Usado em: " + ", ".join(Forja.familias(tema).filter(func(f): return f.slots.has(p.encaixe)).map(func(f): return f.name)), 15, CINZA))
		l.add_child(t)
		var b := Estilo.botao("%d moedas" % p.preco, func(): _agir(Ferraria.comprar_projeto.bind(p), "Aprendeu: %s." % p.nome, "comprar"), 190)
		b.disabled = Jornada.d.moedas < p.preco
		l.add_child(b)
		v.add_child(l)
