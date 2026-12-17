class_name Medidor
extends Node
## Mede o tempo de quadro após aquecimento e encerra.
## Uso: -- --medir=60 [--aquecer=8] [--medir-em=/arquivo.txt]. Desliga o vsync para ver o custo real.

var duracao := 60.0
var aquecer := 8.0
var arquivo := ""
var _amostras := PackedFloat64Array()
var _t := 0.0
var _ant := 0


static func se_pedido(pai: Node, op: Dictionary) -> void:
	if op.has("medir"):
		var m := Medidor.new()
		m.duracao = float(op.medir)
		m.aquecer = float(op.get("aquecer", "8"))
		m.arquivo = op.get("medir-em", "")
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		pai.add_child(m)


func _process(_d: float) -> void:
	var agora := Time.get_ticks_usec()
	if _ant > 0:
		var ms := (agora - _ant) / 1000.0
		_t += ms / 1000.0
		if _t > aquecer:
			_amostras.append(ms)
	_ant = agora
	if _t >= aquecer + duracao:
		_relatar()


func _relatar() -> void:
	set_process(false)
	_amostras.sort()
	var n := _amostras.size()
	var acima := 0
	for a in _amostras:
		if a > 16.7:
			acima += 1
	var txt := "%d quadros em %.0f s | mediana %.2f ms | p95 %.2f ms | p99 %.2f ms | acima de 16,7 ms: %.2f%% | janela %s | %s" % [
		n, duracao, _amostras[n / 2], _amostras[int(n * 0.95)], _amostras[int(n * 0.99)], 100.0 * acima / n,
		get_window().size, "release" if not OS.is_debug_build() else "debug"]
	print("MEDICAO ", txt)
	if arquivo != "":
		var f := FileAccess.open(arquivo, FileAccess.WRITE)
		f.store_line(txt)
	get_tree().quit()
