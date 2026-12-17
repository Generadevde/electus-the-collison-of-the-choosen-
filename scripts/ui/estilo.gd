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
