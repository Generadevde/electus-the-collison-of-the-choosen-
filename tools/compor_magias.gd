extends SceneTree
## Escreve no catálogo os números das magias prontas, calculados da receita. Rode depois de tools/dados_magia.py.


func _initialize() -> void:
	var c := Catalogo.carregar()
	if not c.valido():
		print(c.erros)
		quit(1)
		return
	var r := {}
	for s in c.lista("spells"):
		if s.has("recipe"):
			r[s.id] = s
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(r))
	f.close()
	quit()
