extends BaseTeste
## Zoom da câmera com + e −, e a passagem entre terceira e primeira pessoa.


func test_zoom_e_primeira_pessoa() -> void:
	var antes := [Preferencias.obter("primeira_pessoa"), Preferencias.obter("camera_dist")]
	var p := PlayerInput.new()
	p.primeira = false
	p.distancia = 3.6
	p.zoom(false)
	igual(snappedf(p.distancia, 0.01), 4.2, "− afasta um passo")
	for k in 20:
		p.zoom(false)
	igual(p.distancia, PlayerInput.DIST_MAX, "para no mais longe")
	certo(not p.primeira, "longe é terceira pessoa")
	for k in 20:
		p.zoom(true)
		if p.primeira:
			break
	certo(p.primeira, "aproximar além do mínimo entra na primeira pessoa")
	igual(p.distancia, PlayerInput.DIST_MIN, "e a distância fica no mínimo")
	certo(Preferencias.obter("primeira_pessoa"), "a escolha fica guardada")
	p.zoom(true)
	certo(p.primeira, "+ na primeira pessoa não faz nada")
	p.zoom(false)
	certo(not p.primeira, "− volta para a terceira pessoa")
	igual(p.distancia, PlayerInput.DIST_MIN, "de perto")
	p.free()
	Preferencias.definir("primeira_pessoa", antes[0])
	Preferencias.definir("camera_dist", antes[1])


## O gesto e a cabeça escondida ficam num modificador à parte, que não muda as mãos na arma nem o combate.
func test_modificador_dos_olhos() -> void:
	var a := PoseArma.new()
	certo(not a.so_olhos and not a.sem_cabeca, "o das mãos nasce sem esconder nada")
	a.free()
	igual(InputMap.action_get_events("primeira_pessoa").size(), 1, "tecla da primeira pessoa")
	certo(InputMap.has_action("mapa_mais") and InputMap.has_action("mapa_menos"), "o zoom do minimapa mudou de tecla")
