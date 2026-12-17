class_name Fotografo
extends Node
## Salva capturas em instantes pedidos e encerra. Uso: -- --foto=/pasta/prefixo --foto-em=1,2.5

var prefixo := ""
var tempos: Array = []
var _t := 0.0
var _n := 0


static func se_pedido(pai: Node, op: Dictionary) -> void:
	if op.has("foto"):
		var f := Fotografo.new()
		f.prefixo = op.foto
		f.tempos = Array(String(op.get("foto-em", "1")).split(",")).map(func(s): return float(s))
		pai.add_child(f)


func _process(delta: float) -> void:
	_t += delta
	if _n < tempos.size() and _t >= tempos[_n]:
		_n += 1
		var i := _n
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [prefixo, i])
		if i >= tempos.size():
			get_tree().quit()
