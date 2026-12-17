class_name Inicios
extends RefCounted
## Distribui os participantes no começo da partida. Sem cena: devolve posições XZ; a altura vem da arena.

const MODOS := [["Aleatório inteligente", "aleatorio"], ["Pontos predefinidos", "predefinido"], ["Livre: escolho no mapa", "livre"],
	["Queda aérea", "queda"], ["Centralizado", "centralizado"], ["Por equipes", "equipes"]]
const FOLGA := 0.9

var cat: Catalogo
var mapa: Dictionary
var rng: RandomNumberGenerator


static func criar(c: Catalogo, m: Dictionary, r: RandomNumberGenerator) -> Inicios:
	var i := Inicios.new()
	i.cat = c
	i.mapa = m
	i.rng = r
	return i


## O ponto está dentro do mapa, longe da borda, e não cai em cobertura nem módulo?
func livre(p: Vector2, folga := FOLGA) -> bool:
	var meio: float = mapa.size_m / 2.0 - 1.5
	if absf(p.x) > meio or absf(p.y) > meio:
		return false
	for c in mapa.cover:
		if absf(c.center_xz[0] - p.x) <= c.size_xyz[0] / 2.0 + folga and absf(c.center_xz[1] - p.y) <= c.size_xyz[2] / 2.0 + folga:
			return false
	for k in mapa.modules:
		if cat.ponto_no_modulo(p, k, folga):
			return false
	return true


func _sorteio() -> Vector2:
	var meio: float = mapa.size_m / 2.0 - 2.0
	return Vector2(rng.randf_range(-meio, meio), rng.randf_range(-meio, meio))


## Ponto livre mais perto do desejado, em espiral.
func livre_perto(p: Vector2, outros: Array = [], dist := 0.0, folga := FOLGA) -> Vector2:
	for i in 400:
		var q := p + Vector2.from_angle(i * 2.4) * 0.45 * sqrt(i)
		if livre(q, folga) and _menor(q, outros) >= dist:
			return q
	return Vector2.INF


static func _menor(p: Vector2, outros: Array) -> float:
	var d := INF
	for o in outros:
		d = minf(d, p.distance_to(o))
	return d


## Distância mínima que se tenta garantir para n participantes neste mapa.
func distancia_minima(n: int) -> float:
	return mapa.size_m / sqrt(float(maxi(n, 2))) * 0.55


## Espalha pelo mapa. Cede a distância aos poucos só se não houver lugar. `ja`: pontos ocupados, que não entram no resultado.
func aleatorio(n: int, ja: Array = []) -> Array:
	var r := []
	var d := distancia_minima(n + ja.size())
	var falhas := 0
	while r.size() < n:
		var p := _sorteio()
		if livre(p) and _menor(p, r + ja) >= d:
			r.append(p)
			falhas = 0
			continue
		falhas += 1
		if falhas > 300:
			d *= 0.85
			falhas = 0
			if d < 0.5:
				break
	return r


func predefinido(n: int) -> Array:
	var todos: Array = mapa.spawns.map(func(s): return Vector2(s[0], s[1]))
	if n <= 2 and todos.size() == 2:
		return todos
	var ini := rng.randi() % todos.size()
	var r := []
	for i in mini(n, todos.size()):
		r.append(todos[(ini + int(i * float(todos.size()) / n)) % todos.size()])
	# Mais participantes do que pontos: o resto entra espalhado.
	r.append_array(aleatorio(n - r.size(), r))
	return r


## Aliados a poucos metros entre si; equipes em lados opostos. `equipe_de`: número da equipe de cada participante.
func equipes(equipe_de: Array) -> Array:
	var nomes := {}
	for e in equipe_de:
		if not nomes.has(e):
			nomes[e] = nomes.size()
	var giro := rng.randf() * TAU
	var r := []
	for e in equipe_de:
		var base: Vector2 = Vector2.from_angle(giro + TAU * nomes[e] / nomes.size()) * mapa.size_m * 0.38
		# Primeiro com espaço para a câmera atrás do jogador; sem lugar assim, vale a folga normal.
		var p := livre_perto(base, r, 2.0, 3.0)
		r.append(p if p != Vector2.INF else livre_perto(base, r, 2.0))
	return r


## Onde quem caiu volta: longe dos adversários e, com equipes, de preferência perto de um aliado.
func retorno(inimigos: Array, aliados: Array, aceita: Callable) -> Vector2:
	var melhor := Vector2.INF
	var nota := -INF
	for i in 60:
		var p := _sorteio()
		if not livre(p) or not aceita.call(p):
			continue
		var v := minf(_menor(p, inimigos), 40.0)
		if not aliados.is_empty():
			v -= minf(_menor(p, aliados), 60.0) * 0.4
		if v > nota:
			nota = v
			melhor = p
	return melhor if melhor != Vector2.INF else livre_perto(Vector2.ZERO)


## Centro com mais espaço livre em volta, perto do meio do mapa.
func centro_aberto(raio: float) -> Vector2:
	var melhor := Vector2.ZERO
	var nota := -INF
	for i in 60:
		var c := Vector2.ZERO if i == 0 else Vector2.from_angle(rng.randf() * TAU) * rng.randf() * maxf(mapa.size_m / 2.0 - raio - 4.0, 0.0) * 0.6
		var v := 0.0
		for k in 16:
			v += 1.0 if livre(c + Vector2.from_angle(k * TAU / 16) * raio) else 0.0
			v += 0.5 if livre(c + Vector2.from_angle(k * 2.4) * raio * 0.06 * k) else 0.0
		v -= c.length() / mapa.size_m
		if v > nota:
			nota = v
			melhor = c
	return melhor


func raio_centralizado(n: int) -> float:
	return clampf(n * 3.5 / TAU * 2.0, 12.0, mapa.size_m * 0.4)


## Roda em volta do centro, todos à mesma distância do equipamento.
func centralizado(n: int, centro: Vector2) -> Array:
	var raio := raio_centralizado(n)
	var r := []
	for i in n:
		r.append(livre_perto(centro + Vector2.from_angle(i * TAU / n) * raio, r, 1.5))
	return r


## Equipamento do centro: dois itens por participante, metade armas.
func equipamento(n: int, centro: Vector2) -> Array:
	var r := []
	for i in n * 2:
		var p := livre_perto(centro + Vector2.from_angle(i * 2.4) * (1.5 + 5.0 * sqrt(float(i) / (n * 2))))
		if p != Vector2.INF:
			r.append({"pos_xz": [p.x, p.y], "table": "loot.armas" if i % 2 == 0 else "loot.suprimentos"})
	return r
