class_name Estilo
extends RefCounted
## Aparência comum da interface: painéis escuros, destaque turquesa, como nas referências.

const DESTAQUE := Color(0.25, 0.85, 0.76)
const FUNDO := Color(0.05, 0.065, 0.08, 0.82)
static var _tema: Theme


static func caixa(cor: Color, borda := Color.TRANSPARENT, larg := 0, raio := 8, margem := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(larg)
	s.set_corner_radius_all(raio)
	s.set_content_margin_all(margem)
	return s


static func quadro(ativo: bool) -> StyleBoxFlat:
	return caixa(Color(0.10, 0.16, 0.18, 0.95) if ativo else Color(0.08, 0.10, 0.12, 0.8), DESTAQUE if ativo else Color(0.25, 0.3, 0.33), 2, 8, 8)


static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font_size = 20
	t.set_color("font_color", "Label", Color(0.93, 0.95, 0.95))
	t.set_stylebox("panel", "PanelContainer", caixa(FUNDO))
	t.set_stylebox("normal", "Button", caixa(Color(0.09, 0.12, 0.14, 0.92), Color(0.28, 0.34, 0.37), 1))
	t.set_stylebox("hover", "Button", caixa(Color(0.12, 0.19, 0.21, 0.95), DESTAQUE, 2))
	t.set_stylebox("pressed", "Button", caixa(Color(0.13, 0.36, 0.34, 0.95), DESTAQUE, 2))
	t.set_stylebox("focus", "Button", caixa(Color.TRANSPARENT, DESTAQUE, 2))
	for k in ["normal", "hover", "pressed", "focus"]:
		t.set_stylebox(k, "OptionButton", t.get_stylebox(k, "Button"))
	t.set_stylebox("normal", "LineEdit", caixa(Color(0.07, 0.09, 0.11, 0.95), Color(0.28, 0.34, 0.37), 1, 6, 8))
	t.set_stylebox("panel", "PopupMenu", caixa(Color(0.07, 0.09, 0.11, 0.98), Color(0.28, 0.34, 0.37), 1, 6, 8))
	_tema = t
	return t


static func rotulo(txt: String, tam := 20, cor := Color(0.93, 0.95, 0.95)) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


static func painel(filhos: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for f in filhos:
		p.add_child(f)
	return p


static func barra(cor: Color, tam: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = tam
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("background", caixa(Color(0.12, 0.15, 0.17), Color.TRANSPARENT, 0, 4, 0))
	b.add_theme_stylebox_override("fill", caixa(cor, Color.TRANSPARENT, 0, 4, 0))
	return b


static func botao(txt: String, acao: Callable, largo := 0) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(largo, 46)
	b.pressed.connect(func(): Sons.interface("clique", -4.0))
	b.mouse_entered.connect(func(): if not b.disabled: Sons.interface("foco", -6.0))
	b.pressed.connect(acao)
	return b


static var _icones := {}


## Botão principal da tela, em turquesa cheio.
static func principal(txt: String, acao: Callable, largo := 0) -> Button:
	var b := botao(txt, acao, largo)
	b.add_theme_stylebox_override("normal", caixa(Color(0.12, 0.45, 0.40), DESTAQUE, 1))
	return b


static func icone(modelo: String) -> Texture2D:
	if not _icones.has(modelo):
		var p := "res://assets/electus/icones/%s.png" % modelo
		_icones[modelo] = load(p) if ResourceLoader.exists(p) else null
	return _icones[modelo]


## Linha "rótulo: lista de opções". `opcoes`: Array de [texto, valor]. `mudou` recebe o valor.
static func escolha(rotulo_txt: String, opcoes: Array, atual: Variant, mudou: Callable) -> Control:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 16)
	var r := rotulo(rotulo_txt, 20, Color(0.75, 0.8, 0.82))
	r.custom_minimum_size.x = 170
	l.add_child(r)
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(300, 42)
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in opcoes.size():
		o.add_item(opcoes[i][0])
		if opcoes[i][1] == atual:
			o.select(i)
	o.item_selected.connect(func(i): mudou.call(opcoes[i][1]))
	l.add_child(o)
	return l


static func deslizador(rotulo_txt: String, mn: float, mx: float, passo: float, atual: float, mudou: Callable, formato := "%.2f") -> Control:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 16)
	var r := rotulo(rotulo_txt, 20, Color(0.75, 0.8, 0.82))
	r.custom_minimum_size.x = 170
	l.add_child(r)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	s.value = atual
	s.custom_minimum_size = Vector2(210, 30)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_child(s)
	var v := rotulo(formato % atual, 18)
	v.custom_minimum_size.x = 64
	l.add_child(v)
	s.value_changed.connect(func(x): v.text = formato % x; mudou.call(x))
	return l


static func marcar(txt: String, atual: bool, mudou: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = txt
	c.button_pressed = atual
	c.toggled.connect(mudou)
	return c
