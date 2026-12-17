class_name ValidadorEsquema
extends RefCounted
## Validador do subconjunto do JSON Schema usado em catalogo.schema.json.
## Mesmo comportamento de tools/verificar.py, para o jogo não depender de Python.


static func validar(v: Variant, s: Dictionary, caminho: String = "$") -> PackedStringArray:
	var erros := PackedStringArray()
	if s.has("const") and not _igual(v, s["const"]):
		erros.append("%s: deve ser %s" % [caminho, str(s["const"])])
	if s.has("enum"):
		var achou := false
		for e in s["enum"]:
			if _igual(v, e):
				achou = true
		if not achou:
			erros.append("%s: deve ser um de %s" % [caminho, str(s["enum"])])
	if s.has("type"):
		var tipos: Array = s["type"] if s["type"] is Array else [s["type"]]
		var ok := false
		for t in tipos:
			if _tipo_ok(v, t):
				ok = true
		if not ok:
			erros.append("%s: tipo deve ser %s" % [caminho, str(s["type"])])
			return erros
	if v is Dictionary:
		for r in s.get("required", []):
			if not v.has(r):
				erros.append("%s: campo obrigatório ausente \"%s\"" % [caminho, r])
		var props: Dictionary = s.get("properties", {})
		for k in v:
			if props.has(k):
				erros.append_array(validar(v[k], props[k], "%s.%s" % [caminho, k]))
			elif s.get("additionalProperties", true) is bool and s.get("additionalProperties", true) == false:
				erros.append("%s: campo não permitido \"%s\"" % [caminho, k])
			elif s.get("additionalProperties") is Dictionary:
				erros.append_array(validar(v[k], s["additionalProperties"], "%s.%s" % [caminho, k]))
	if v is Array:
		if s.has("minItems") and v.size() < s["minItems"]:
			erros.append("%s: mínimo de %d itens" % [caminho, s["minItems"]])
		if s.has("maxItems") and v.size() > s["maxItems"]:
			erros.append("%s: máximo de %d itens" % [caminho, s["maxItems"]])
		if s.get("uniqueItems", false):
			var vistos := {}
			for x in v:
				var chave := JSON.stringify(x, "", true)
				if vistos.has(chave):
					erros.append("%s: itens repetidos" % caminho)
					break
				vistos[chave] = true
		if s.has("items"):
			for i in v.size():
				erros.append_array(validar(v[i], s["items"], "%s[%d]" % [caminho, i]))
	if v is String:
		if s.has("minLength") and v.length() < s["minLength"]:
			erros.append("%s: texto curto demais" % caminho)
		if s.has("pattern"):
			var re := RegEx.create_from_string(s["pattern"])
			if re.search(v) == null:
				erros.append("%s: não segue o padrão %s" % [caminho, s["pattern"]])
	if v is float or v is int:
		if s.has("minimum") and v < s["minimum"]:
			erros.append("%s: mínimo %s" % [caminho, str(s["minimum"])])
		if s.has("maximum") and v > s["maximum"]:
			erros.append("%s: máximo %s" % [caminho, str(s["maximum"])])
	return erros


static func _tipo_ok(v: Variant, t: String) -> bool:
	match t:
		"object": return v is Dictionary
		"array": return v is Array
		"string": return v is String
		"boolean": return v is bool
		"number": return v is float or v is int
		"integer": return v is int or (v is float and v == floor(v))
		"null": return v == null
	return false


static func _igual(a: Variant, b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return float(a) == float(b)
	if typeof(a) != typeof(b):
		return false
	return a == b
