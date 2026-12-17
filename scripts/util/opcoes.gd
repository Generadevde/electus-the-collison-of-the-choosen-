class_name Opcoes
extends RefCounted
## Lê opções de linha de comando depois de "--": --nome=valor ou --nome.


static func ler() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		var s := a.trim_prefix("--")
		var i := s.find("=")
		if i < 0: r[s] = "1"
		else: r[s.substr(0, i)] = s.substr(i + 1)
	return r
