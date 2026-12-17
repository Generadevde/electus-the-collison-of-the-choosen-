class_name Perfil
extends RefCounted
## Perfil local em user://profile.json: XP, nível, estatísticas, histórico e conquistas.
## O nível é só registro: nenhuma regra de combate o consulta.
## Grava num temporário, relê, guarda o anterior em .bak e só então substitui.

const VERSAO := 1
const HISTORICO := 100
const TITULOS := [[30, "Electus"], [20, "Campeão"], [10, "Veterano"], [5, "Combatente"], [1, "Novato"]]
const CONQUISTAS := {"primeira_vitoria": "Primeira vitória", "dez_vitorias": "Dez vitórias", "cinco_numa": "Cinco eliminações numa partida",
	"dominio": "Domínio de arma: 25 eliminações com a mesma", "dois_temas": "Venceu nos temas Medieval e Futurista", "criador": "Primeira criação salva"}

static var pasta := "user://"
static var _dados := {}
static var _de := ""          ## pasta de onde _dados veio


static func arquivo() -> String:
	return pasta.path_join("profile.json")


static func novo(nome: String) -> Dictionary:
	return {"schema_version": VERSAO, "id": "perfil_%d_%04d" % [int(Time.get_unix_time_from_system()), randi() % 10000], "nome": nome, "xp": 0,
		"partidas": 0, "vitorias": 0, "eliminacoes": 0, "dano": 0, "tempo": 0.0, "modos": {}, "temas": {}, "armas": {}, "personagens": {}, "conquistas": {}, "historico": []}


static func _ler(c: String) -> Dictionary:
	if not FileAccess.file_exists(c):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(c)) != OK or not j.data is Dictionary:
		return {}
	var base := novo("")
	for k in base:
		if not j.data.has(k) or (typeof(j.data[k]) != typeof(base[k]) and not (j.data[k] is float and base[k] is int)):
			return {}
	return j.data


static func dados() -> Dictionary:
	if _de == pasta and not _dados.is_empty():
		return _dados
	_de = pasta
	_dados = _ler(arquivo())
	if _dados.is_empty():
		_dados = _ler(arquivo() + ".bak")
		if FileAccess.file_exists(arquivo()):
			# Não apaga o que não entendeu: guarda de lado.
			DirAccess.rename_absolute(arquivo(), arquivo() + ".ilegivel")
	if _dados.is_empty():
		_dados = novo("Jogador")
	return _dados


static func salvar() -> bool:
	DirAccess.make_dir_recursive_absolute(pasta)
	var tmp := arquivo() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null or not f.store_string(JSON.stringify(dados(), " ")):
		return false
	f.close()
	if _ler(tmp).is_empty():
		DirAccess.remove_absolute(tmp)
		return false
	if not _ler(arquivo()).is_empty():
		DirAccess.copy_absolute(arquivo(), arquivo() + ".bak")
	return DirAccess.rename_absolute(tmp, arquivo()) == OK


## Nível a partir do XP: cada nível custa `level_step` a mais que o anterior.
static func nivel(xp: float, regras: Dictionary) -> Dictionary:
	var n := 1
	var custo: float = regras.level_base
	while xp >= custo:
		xp -= custo
		n += 1
		custo += regras.level_step
	return {"nivel": n, "tem": int(xp), "falta": int(custo)}


static func titulo(n: int) -> String:
	for t in TITULOS:
		if n >= t[0]:
			return t[1]
	return TITULOS[-1][1]


## Registra uma partida uma única vez (pelo id). Devolve {xp, nivel, subiu, conquistas} ou {} se não valeu.
static func registrar(p: Dictionary, regras: Dictionary) -> Dictionary:
	var d := dados()
	if p.tempo < regras.min_seconds and not p.venceu or d.historico.any(func(h): return h.id == p.id):
		return {}
	var xp := int(regras.xp_match + regras.xp_kill * p.eliminacoes + regras.xp_minute * minf(p.tempo / 60.0, regras.minutes_max) + (regras.xp_win if p.venceu else 0.0))
	var antes: int = nivel(d.xp, regras).nivel
	d.xp += xp
	d.partidas += 1
	d.vitorias += int(p.venceu)
	for k in ["eliminacoes", "dano", "tempo"]:
		d[k] += p[k]
	_somar(d.modos, p.modo, p, xp)
	_somar(d.temas, p.tema, p, xp)
	if p.personagem != "":
		_somar(d.personagens, p.personagem, p, xp)
		d.personagens[p.personagem].nome = p.personagem_nome
	for a in p.armas:
		d.armas[a] = d.armas.get(a, 0) + p.armas[a]
	var h := p.duplicate()
	h.erase("armas")
	h.quando = Time.get_datetime_string_from_system().replace("T", " ").left(16)
	h.xp = xp
	d.historico.push_front(h)
	d.historico = d.historico.slice(0, HISTORICO)
	var novas := []
	for c in [["primeira_vitoria", d.vitorias >= 1], ["dez_vitorias", d.vitorias >= 10], ["cinco_numa", p.eliminacoes >= 5],
			["dominio", d.armas.values().any(func(x): return x >= 25)],
			["dois_temas", d.temas.get("theme.medieval", {}).get("vitorias", 0) > 0 and d.temas.get("theme.futurista", {}).get("vitorias", 0) > 0]]:
		if c[1] and conquistar(c[0], false):
			novas.append(CONQUISTAS[c[0]])
	salvar()
	var n: int = nivel(d.xp, regras).nivel
	return {"xp": xp, "nivel": n, "subiu": n > antes, "conquistas": novas}


static func conquistar(id: String, gravar := true) -> bool:
	if dados().conquistas.has(id):
		return false
	dados().conquistas[id] = Time.get_date_string_from_system()
	if gravar:
		salvar()
	return true


static func _somar(grupo: Dictionary, chave: String, p: Dictionary, xp: int) -> void:
	var g: Dictionary = grupo.get_or_add(chave, {"partidas": 0, "vitorias": 0, "eliminacoes": 0, "xp": 0})
	g.partidas += 1
	g.vitorias += int(p.venceu)
	g.eliminacoes += p.eliminacoes
	g.xp += xp


static func renomear(nome: String) -> void:
	if nome.strip_edges() != "":
		dados().nome = nome.strip_edges()
		salvar()


static func _guardado(id: String) -> String:
	return pasta.path_join("profiles/%s.json" % id)


## Outros perfis guardados: [[nome, id]].
static func outros() -> Array:
	var r := []
	for f in DirAccess.get_files_at(pasta.path_join("profiles")) if DirAccess.dir_exists_absolute(pasta.path_join("profiles")) else PackedStringArray():
		var d := _ler(pasta.path_join("profiles").path_join(f))
		if not d.is_empty() and d.id != dados().id:
			r.append([d.nome, d.id])
	return r


## Guarda o perfil atual e passa para outro (existente) ou para um novo. Nada é apagado.
static func trocar(id: String, nome_novo := "") -> bool:
	if not salvar():
		return false
	DirAccess.make_dir_recursive_absolute(pasta.path_join("profiles"))
	if DirAccess.copy_absolute(arquivo(), _guardado(dados().id)) != OK:
		return false
	var d := _ler(_guardado(id)) if id != "" else novo(nome_novo)
	if d.is_empty():
		return false
	_dados = d
	return salvar()
