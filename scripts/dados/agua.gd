class_name Agua
extends RefCounted
## Formas de água de um mapa, sem depender de cena: lago (círculo), rio (faixa ao longo de uma linha) e mar
## (faixa encostada num lado da arena, que segue até o horizonte). Servem ao desenho, ao som, ao minimapa e ao nado.

const LADOS := {"norte": Vector2(0, -1), "sul": Vector2(0, 1), "oeste": Vector2(-1, 0), "leste": Vector2(1, 0)}


static func tipo(a: Dictionary) -> String:
	return a.get("kind", "lake")


static func linha(a: Dictionary) -> PackedVector2Array:
	var r := PackedVector2Array()
	for q in a.get("path_xz", [a.center_xz, a.center_xz]):
		r.append(Vector2(q[0], q[1]))
	return r


## Distância com sinal até a margem: negativa dentro da água, positiva fora. `lado_m` = tamanho do mapa.
static func margem(a: Dictionary, p: Vector2, lado_m: float) -> float:
	match tipo(a):
		"river":
			var l := linha(a)
			var d := INF
			for i in l.size() - 1:
				d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])))
			return d - float(a.radius_m)
		"sea":
			var n: Vector2 = LADOS.get(a.get("side", "sul"), Vector2(0, 1))
			# a água começa a radius_m da borda daquele lado e vai para fora
			return (lado_m / 2.0 - float(a.radius_m)) - p.dot(n)
		_:
			return p.distance_to(Vector2(a.center_xz[0], a.center_xz[1])) - float(a.radius_m)


static func dentro(a: Dictionary, p: Vector2, lado_m: float) -> bool:
	return margem(a, p, lado_m) < 0.0


## A água do mapa que cobre o ponto, ou {}.
static func em(mapa: Dictionary, p: Vector2) -> Dictionary:
	for a in mapa.get("water", []):
		if dentro(a, p, float(mapa.size_m)):
			return a
	return {}


## Fundo que o editor escava sob a água nova: raso na margem, mais fundo para dentro (o mar desce como praia).
static func fundo(a: Dictionary, p: Vector2, lado_m: float) -> float:
	var m := -margem(a, p, lado_m)
	if m <= -1.5:
		return INF      # longe da água: não mexe
	var funda := 4.0 if tipo(a) == "sea" else 1.6
	var rampa := 14.0 if tipo(a) == "sea" else 3.0
	return float(a.level_m) + 0.15 - funda * smoothstep(-1.5, rampa, m)
