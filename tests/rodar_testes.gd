extends SceneTree
## Executa tests/teste_*.gd. Uso: tools/testar.sh  (ou -- --so=nome para um arquivo; --so=a,b para vários)


func _initialize() -> void:
	await process_frame
	# Nunca tocar no perfil de verdade de quem joga nesta máquina.
	load("res://scripts/util/perfil.gd").pasta = "user://teste_perfil"
	var so := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--so="):
			so = a.trim_prefix("--so=")
	var prefixo := "janela_" if OS.get_cmdline_user_args().has("--janela") else "teste_"
	var total := 0
	var ruins := 0
	var verif := 0
	for f in DirAccess.get_files_at("res://tests"):
		if not (f.begins_with(prefixo) and f.ends_with(".gd")) or (so != "" and not Array(so.split(",")).any(func(x): return f.contains(x))):
			continue
		var script: GDScript = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			print("FALHA  %s não carregou" % f)
			ruins += 1
			continue
		for m in script.get_script_method_list():
			if not m.name.begins_with("test_"):
				continue
			var t: BaseTeste = script.new()
			t.arvore = self
			await t.call(m.name)
			total += 1
			verif += t.verificacoes
			if t.falhas.is_empty() and t.verificacoes > 0:
				print("ok     %s.%s" % [f.get_basename(), m.name])
			else:
				ruins += 1
				print("FALHA  %s.%s" % [f.get_basename(), m.name])
				for x in (t.falhas if not t.falhas.is_empty() else PackedStringArray(["nenhuma verificação executada"])):
					print("         " + x)
	print("\n%d testes, %d verificações, %d falhas" % [total, verif, ruins])
	quit(1 if ruins > 0 or total == 0 else 0)
