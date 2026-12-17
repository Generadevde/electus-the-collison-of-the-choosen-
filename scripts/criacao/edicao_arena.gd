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
	var f := {"h": relevo.h.duplicate()}
	for k in ["modules", "spawns", "loot_points", "weather"]:
		f[k] = mapa[k].duplicate(true)
	return f


func _por_foto(f: Dictionary) -> void:
	relevo.h = f.h.duplicate()
	for k in ["modules", "spawns", "loot_points", "weather"]:
		mapa[k] = f[k].duplicate(true)
	sel = {}
	salvo = false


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
