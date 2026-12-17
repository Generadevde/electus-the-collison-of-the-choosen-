class_name Relevo
extends RefCounted
## Grade de alturas em metros. Malha e colisão saem das mesmas amostras. Sem dependência de cena.

const MIN := -6.0
const MAX := 10.0

var n := 51
var passo := 1.0
var origem := Vector2(-25, -25)
var h := PackedFloat32Array()


static func plano(lado := 51, passo_m := 1.0) -> Relevo:
	var r := Relevo.new()
	r.n = lado
	r.passo = passo_m
	r.origem = Vector2.ONE * -(lado - 1) * passo_m / 2.0
	r.h.resize(lado * lado)
	return r


static func de_dados(d: Dictionary) -> Relevo:
	var r := Relevo.new()
	r.n = int(d.size)
	r.passo = d.step_m
	r.origem = Vector2(d.origin_xz[0], d.origin_xz[1])
	r.h = PackedFloat32Array(d.heights)
	return r


func para_dados() -> Dictionary:
	return {"origin_xz": [origem.x, origem.y], "step_m": passo, "size": n, "heights": Array(h).map(func(x): return snappedf(x, 0.001))}


func amostra(x: int, z: int) -> float:
	return h[clampi(z, 0, n - 1) * n + clampi(x, 0, n - 1)]


## Altura no ponto, na mesma divisão em triângulos usada pela malha.
func altura(p: Vector2) -> float:
	var g := (p - origem) / passo
	g = g.clamp(Vector2.ZERO, Vector2.ONE * (n - 1))
	var x := mini(int(g.x), n - 2)
	var z := mini(int(g.y), n - 2)
	var u := g.x - x
	var v := g.y - z
	var a := amostra(x, z)
	var b := amostra(x + 1, z)
	var c := amostra(x, z + 1)
	var d := amostra(x + 1, z + 1)
	if u + v <= 1.0:
		return a + (b - a) * u + (c - a) * v
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


## Pincelada. modo: elevar, rebaixar, suavizar ou nivelar (leva para `alvo`). Devolve se algo mudou.
func pincelar(centro: Vector2, raio: float, forca: float, modo: String, alvo := 0.0) -> bool:
	var base := h.duplicate()
	var mudou := false
	for z in n:
		for x in n:
			var dist := (origem + Vector2(x, z) * passo).distance_to(centro)
			# A borda fica em zero, para emendar com o terreno de fora.
			if dist >= raio or x == 0 or z == 0 or x == n - 1 or z == n - 1:
				continue
			var i := z * n + x
			var f := forca * smoothstep(0.0, 1.0, 1.0 - dist / raio)
			var novo := base[i]
			match modo:
				"elevar": novo += f
				"rebaixar": novo -= f
				"nivelar": novo = lerpf(novo, alvo, clampf(f, 0.0, 1.0))
				"suavizar":
					var soma := 0.0
					for dz in [-1, 0, 1]:
						for dx in [-1, 0, 1]:
							soma += base[clampi(z + dz, 0, n - 1) * n + clampi(x + dx, 0, n - 1)]
					novo = lerpf(novo, soma / 9.0, clampf(f, 0.0, 1.0))
			novo = clampf(novo, MIN, MAX)
			if novo != h[i]:
				h[i] = novo
				mudou = true
	return mudou


func malha() -> ArrayMesh:
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for z in n:
		for x in n:
			var p := origem + Vector2(x, z) * passo
			v.append(Vector3(p.x, amostra(x, z), p.y))
			nor.append(Vector3(amostra(x - 1, z) - amostra(x + 1, z), 2.0 * passo, amostra(x, z - 1) - amostra(x, z + 1)).normalized())
			uv.append(Vector2(x, z) / (n - 1))
	for z in n - 1:
		for x in n - 1:
			var i := z * n + x
			idx.append_array([i, i + 1, i + n, i + 1, i + n + 1, i + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Forma de colisão. O nó que a usa precisa de escala `passo` em X e Z e ficar no centro da grade.
func forma() -> HeightMapShape3D:
	var f := HeightMapShape3D.new()
	f.map_width = n
	f.map_depth = n
	f.map_data = h
	return f


func centro() -> Vector2:
	return origem + Vector2.ONE * (n - 1) * passo / 2.0
