class_name EdicaoArena
extends RefCounted
## Estado e operações da arena em edição, sem depender de cena. Desfaz por cópias do mapa.

const PASSOS := 60
const GRADE := 0.5

var doc: Dictionary          ## catálogo completo da criação
var mapa: Dictionary         ## registro dentro de doc
var relevo: Relevo
var sel := {}                ## {"tipo": "modulo"|"inicio"|"loot", "i": índice} ou vazio
var encaixe := true
var camera := {}             ## posição da câmera do editor, para voltar depois do teste
var salvo := true
var remontar := false        ## tamanho, água, piso ou cores mudaram: o editor refaz a arena inteira

const ESTRUTURA := ["size_m", "water", "ground", "floor", "border"]
const CORES_PADRAO := {"grass_a": "#4d6e24", "grass_b": "#6e8733", "soil": "#94734d", "foliage": "#ffffff", "grass": 1.0,
	"water": "#2f6f86", "sand": "#dbc48f", "stone": "#85827d"}
const CORES := [["Grama", "grass_a"], ["Grama clara", "grass_b"], ["Terra", "soil"], ["Areia", "sand"], ["Pedra", "stone"],
	["Água", "water"], ["Folhagem", "foliage"]]
var _antes: Array = []
var _depois: Array = []


static func nova(nome: String) -> EdicaoArena:
	var id := Criacoes.novo_id("arena")
	return de_doc(Criacoes.nova("arena", nome, {"id": "map." + id, "name": nome, "size_m": 50, "floor": "grama", "border": "muro",
		"spawns": [[-20, 0], [20, 0], [0, -20], [0, 20]], "cover": [], "modules": [], "loot_points": [], "areas": [], "paths": [],
		"terrain": Relevo.plano().para_dados()}))


static func de_doc(d: Dictionary) -> EdicaoArena:
	var e := EdicaoArena.new()
	e.doc = d
	for m in d.maps:
		if m.id == d.creation.target:
			e.mapa = m
	if not e.mapa.has("terrain"):
		e.mapa.terrain = Relevo.plano(int(e.mapa.size_m) + 1).para_dados()
	if not e.mapa.has("weather"):
		e.mapa.weather = {"base": "weather.limpo"}
	e.relevo = Relevo.de_dados(e.mapa.terrain)
	return e


func _foto() -> Dictionary:
	var f := {"h": relevo.h.duplicate(), "tinta": relevo.tinta.duplicate(), "n": relevo.n, "origem": relevo.origem}
	for k in ["modules", "spawns", "loot_points", "weather"] + ESTRUTURA:
		f[k] = mapa[k].duplicate(true) if mapa.get(k) is Array or mapa.get(k) is Dictionary else mapa.get(k)
	return f


func _por_foto(f: Dictionary) -> void:
	for k in ESTRUTURA:
		if mapa.get(k) != f[k]:
			remontar = true
	relevo.h = f.h.duplicate()
	relevo.tinta = f.tinta.duplicate()
	relevo.n = f.n
	relevo.origem = f.origem
	for k in ["modules", "spawns", "loot_points", "weather"] + ESTRUTURA:
		if f[k] == null:
			mapa.erase(k)
		else:
			mapa[k] = f[k].duplicate(true) if f[k] is Array or f[k] is Dictionary else f[k]
	sel = {}
	salvo = false


## Tamanho da arena (lado em metros). O relevo cresce ou encolhe pelo centro; o que ficou fora some
## (módulos) ou vem para dentro (inícios e loot). Devolve quantos módulos saíram.
func redimensionar(lado_m: int) -> int:
	lado_m = clampi(lado_m, 30, LADO_MAX)
	if lado_m == int(mapa.size_m):
		return 0
	marcar()
	mapa.size_m = lado_m
	var passo := passo_para(lado_m)
	if passo == relevo.passo and is_equal_approx(fmod(lado_m, passo), 0.0):
		relevo.redimensionar(int(lado_m / passo) + 1)
	else:
		relevo.reamostrar(lado_m, passo)
	var lim := lado_m / 2.0 - 1.0
	var antes: int = mapa.modules.size()
	mapa.modules = mapa.modules.filter(func(m): return absf(m.pos_xz[0]) <= lim and absf(m.pos_xz[1]) <= lim)
	for i in mapa.spawns.size():
		mapa.spawns[i] = ajustar(Vector2(mapa.spawns[i][0], mapa.spawns[i][1]))
	for l in mapa.loot_points:
		l.pos_xz = ajustar(Vector2(l.pos_xz[0], l.pos_xz[1]))
	for a in mapa.get("water", []):
		if Agua.tipo(a) == "sea":
			a.center_xz = _borda(a.side)
	sel = {}
	remontar = true
	return antes - mapa.modules.size()


const LADO_MAX := 600      ## arena gigante: com grade de 4 m, 151 amostras por lado (o limite do relevo)


## Espaço entre amostras do relevo para caber em 151 por lado: 1 m até 150 m, 2 m até 300 m, 4 m até 600 m.
static func passo_para(lado_m: float) -> float:
	return 1.0 if lado_m <= 150.0 else 2.0 if lado_m <= 300.0 else 4.0


func _borda(lado: String) -> Array:
	var n: Vector2 = Agua.LADOS[lado] * mapa.size_m / 2.0
	return [n.x, n.y]


## Água nova (lago, rio ou mar). Escava o fundo para a água ficar abaixo do chão, com margem suave.
func adicionar_agua(a: Dictionary) -> void:
	marcar()
	if Agua.tipo(a) == "sea":
		a.center_xz = _borda(a.get("side", "sul"))
	if not mapa.has("water"):
		mapa.water = []
	mapa.water.append(a)
	var t: float = mapa.size_m
	for z in range(1, relevo.n - 1):
		for x in range(1, relevo.n - 1):
			var f := Agua.fundo(a, relevo.origem + Vector2(x, z) * relevo.passo, t)
			var i := z * relevo.n + x
			if f < relevo.h[i]:
				relevo.h[i] = clampf(f, Relevo.MIN, Relevo.MAX)
	remontar = true


## Tira a água que cobre o ponto (o fundo escavado fica; o desfazer volta tudo).
func apagar_agua_em(p: Vector2) -> bool:
	for i in mapa.get("water", []).size():
		if Agua.dentro(mapa.water[i], p, mapa.size_m):
			marcar()
			mapa.water.remove_at(i)
			remontar = true
			return true
	return false


## Cor de um material do chão (grama, terra, areia, pedra, água, folhagem). Cria as cores do mapa se não houver.
func definir_cor(campo: String, cor: Color) -> void:
	marcar()
	if not mapa.has("ground"):
		mapa.ground = CORES_PADRAO.duplicate()
	mapa.ground[campo] = "#" + cor.to_html(false)
	remontar = true


func cor(campo: String) -> Color:
	return Color(mapa.get("ground", CORES_PADRAO).get(campo, CORES_PADRAO[campo]))


func definir_piso(campo: String, valor: String) -> void:
	marcar()
	mapa[campo] = valor
	remontar = true


## Chamar antes de cada mudança (uma vez por arrasto ou pincelada).
func marcar() -> void:
	_antes.append(_foto())
	if _antes.size() > PASSOS:
		_antes.pop_front()
	_depois.clear()
	salvo = false


func desfazer() -> bool:
	if _antes.is_empty():
		return false
	_depois.append(_foto())
	_por_foto(_antes.pop_back())
	return true


func refazer() -> bool:
	if _depois.is_empty():
		return false
	_antes.append(_foto())
	_por_foto(_depois.pop_back())
	return true


func ajustar(p: Vector2) -> Array:
	var lim: float = mapa.size_m / 2.0 - 1.0
	if encaixe:
		p = (p / GRADE).round() * GRADE
	p = p.clamp(Vector2.ONE * -lim, Vector2.ONE * lim)
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01)]


func adicionar_modulo(id: String, p: Vector2, rot := 0.0) -> void:
	marcar()
	mapa.modules.append({"module": id, "pos_xz": ajustar(p), "rot_deg": rot})
	sel = {"tipo": "modulo", "i": mapa.modules.size() - 1}


func adicionar_inicio(p: Vector2) -> void:
	marcar()
	mapa.spawns.append(ajustar(p))
	sel = {"tipo": "inicio", "i": mapa.spawns.size() - 1}


func adicionar_loot(p: Vector2, tabela: String) -> void:
	marcar()
	mapa.loot_points.append({"pos_xz": ajustar(p), "table": tabela})
	sel = {"tipo": "loot", "i": mapa.loot_points.size() - 1}


func lista_de(tipo: String) -> Array:
	return mapa[{"modulo": "modules", "inicio": "spawns", "loot": "loot_points"}[tipo]]


func pos_sel() -> Vector2:
	var x = lista_de(sel.tipo)[sel.i]
	var p: Array = x if x is Array else x.pos_xz
	return Vector2(p[0], p[1])


## Sem marcar: o arrasto chama marcar() uma vez no começo.
func mover(p: Vector2) -> void:
	var l := lista_de(sel.tipo)
	if sel.tipo == "inicio":
		l[sel.i] = ajustar(p)
	else:
		l[sel.i].pos_xz = ajustar(p)


func girar(graus: float) -> void:
	if sel.get("tipo") == "modulo":
		marcar()
		var m: Dictionary = mapa.modules[sel.i]
		m.rot_deg = fposmod(m.rot_deg + graus, 360.0)


func escalar(f: float) -> void:
	if sel.get("tipo") == "modulo":
		marcar()
		var m: Dictionary = mapa.modules[sel.i]
		m.scale = snappedf(clampf(m.get("scale", 1.0) * f, 0.5, 2.0), 0.01)


func duplicar() -> void:
	if sel.is_empty():
		return
	marcar()
	var l := lista_de(sel.tipo)
	var copia = l[sel.i].duplicate(true)
	var p := pos_sel() + Vector2(1.0, 1.0)
	l.append(copia)
	sel.i = l.size() - 1
	mover(p)


func apagar() -> void:
	if sel.is_empty():
		return
	marcar()
	lista_de(sel.tipo).remove_at(sel.i)
	sel = {}


## Item marcado mais próximo do ponto, para selecionar o que não tem colisor.
func perto_de(p: Vector2, raio := 1.3) -> Dictionary:
	var melhor := {}
	for tipo in ["inicio", "loot", "modulo"]:
		var l := lista_de(tipo)
		for i in l.size():
			var q: Array = l[i] if l[i] is Array else l[i].pos_xz
			var d := p.distance_to(Vector2(q[0], q[1]))
			if d < raio:
				raio = d
				melhor = {"tipo": tipo, "i": i}
	return melhor


## Leva o relevo para os dados e devolve os erros do catálogo inteiro.
func fechar() -> PackedStringArray:
	mapa.terrain = relevo.para_dados()
	return Catalogo.de_dicionario(doc).erros


func renomear(nome: String) -> void:
	if nome.strip_edges() != "":
		doc.creation.name = nome.strip_edges()
		mapa.name = doc.creation.name
		salvo = false


func salvar() -> PackedStringArray:
	var e := fechar()
	if e.is_empty():
		e = Criacoes.salvar(doc)
	salvo = e.is_empty()
	return e


## Configuração de partida para o botão Testar.
func config_teste(so_bots := false) -> Dictionary:
	var c: Dictionary = Sessao.battle_royale(mini(mapa.spawns.size(), 8) - 1, "difficulty.normal", false, mapa.id)
	c.so_bots = so_bots
	if mapa.loot_points.is_empty():
		c.loot = false
		c.ator = "actor.duelista"
	return c
