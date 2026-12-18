class_name Habilidades
extends RefCounted
## Passivas e ativas das peças forjadas durante a luta. Vale igual para o jogador e para os bots.

static var _ativas := {}
static var _toques := {}


## A magia de uma habilidade ativa, no formato do catálogo.
static func magia(id: String) -> Dictionary:
	if not _ativas.has(id):
		var a := Forja.achar("actives", id)
		var m := {"id": "spell.ativa_" + id, "name": a.name, "text": "", "recipe": a.recipe, "balance": "equilibrado", "effects": [], "vfx": []}
		m.merge(Magia.compor(a.recipe, Magia._vigentes()))
		m.cost = 0.0
		_ativas[id] = m
	return _ativas[id]


## Magia mínima que carrega só o elemento de um golpe.
static func _toque(elemento: String) -> Dictionary:
	if not _toques.has(elemento):
		var r := {"element": "element." + elemento, "form": "form.projetil", "touch": "", "power": 0.4}
		var m := {"id": "spell.toque_" + elemento, "name": "", "recipe": r, "effects": [], "vfx": []}
		m.merge(Magia.compor(r, Magia._vigentes()))
		_toques[elemento] = m
	return _toques[elemento]


## Bônus fixos de quem luta: passiva da arma na mão e o que está vestido. Soma em `b`.
static func fixos(e: EstadoCombate, b: Dictionary) -> void:
	var a := e.arma_atual()
	var fontes := [Forja.passiva(a.get("passive", "")).get("boon", {})]
	for p in e.passivas_traje:
		fontes.append(Forja.passiva(p).get("boon", {}))
	for f in fontes:
		for k in f:
			b[k] = maxf(b.get(k, 0.0), f[k]) if k == "armor_cap" else b.get(k, 0.0) + f[k]
	for x in [["passo", "speed_pct"], ["resist", "resist_pct"], ["dano", "damage_pct"], ["firme", "steady_pct"], ["recarga_magia", "recharge_pct"]]:
		if e.traje.has(x[0]):
			b[x[1]] = b.get(x[1], 0.0) + e.traje[x[0]]
	if a.has("move_pct"):
		b.speed_pct = b.get("speed_pct", 0.0) + a.move_pct


## Muda o dano dos impactos deste passo e devolve os que nascem deles (explosão, corrente, espinhos).
static func aplicar(impactos: Array, lista: Array[Combatente], campo: CampoMagico) -> Array:
	var novos := []
	for i in impactos:
		if i.atacante < 0 or i.dano <= 0 or i.atacante == i.alvo:
			continue
		var c := lista[i.atacante]
		var b := lista[i.alvo]
		var e := c.estado
		var x := b.estado
		if e.traje.has("magia") and String(i.arma).begins_with("spell."):
			i.dano = roundi(i.dano * (1.0 + e.traje.magia / 100.0))
		var reg: Dictionary = i.get("reg", {})
		if not reg.is_empty() and reg.kind == "melee" and not i.guardado:
			for p in x.passivas_traje:
				var volta: float = Forja.passiva(p).get("thorns", 0.0)
				if volta > 0.0:
					novos.append({"atacante": i.alvo, "alvo": i.atacante, "guardado": false, "arma": "", "leve": true, "dano": maxi(roundi(i.dano * volta / 100.0), 1)})
		for el in reg.get("elements", []):  # módulo de elemento: efeito mais fraco que o da magia
			novos.append_array(campo.tocar_elemento(c, _toque(el), b, i.dano, i.guardado, lista, clampf(i.dano / 25.0, 0.12, 0.9) * 0.7))
		var p := Forja.passiva(reg.get("passive", ""))
		if p.is_empty():
			continue
		var f := 1.0
		if p.has("low_target") and x.vida < x.vida_max * 0.34:
			f += p.low_target / 100.0
		if p.has("full_target") and x.vida >= x.vida_max and x.protecao >= 0:
			f += p.full_target / 100.0
		if p.has("low_self"):
			f += p.low_self / 100.0 * (1.0 - float(e.vida) / e.vida_max)
		if p.has("nth"):
			e.seguidos += 1
			if e.seguidos % int(p.nth) == 0:
				f *= p.nth_factor
		i.dano = maxi(roundi(i.dano * f), 1)
		if p.has("haste"):
			e.embalo = minf(e.embalo + p.haste, p.haste_max)
			e.embalo_s = p.haste_s
		if p.has("hit_energy") and not e.magias.is_empty():
			e.energia = minf(e.energia + p.hit_energy, e.energia_max())
		if p.has("element"):
			novos.append_array(campo.tocar_elemento(c, _toque(p.element), b, i.dano, i.guardado, lista, clampf(i.dano / 25.0, 0.12, 0.9)))
		if p.has("splash_m"):
			Efeitos.explosao(campo, b.torso(), Color(reg.get("color", "#ffb060")), p.splash_m * 0.6, 0.6)
			for j in lista.size():
				var o := lista[j]
				if j != i.alvo and o != c and o.estado.vivo() and e.pode_atingir(o.estado) and o.torso().distance_to(b.torso()) < p.splash_m and CombatResolver.tem_visao(b, o):
					novos.append({"atacante": i.atacante, "alvo": j, "guardado": false, "arma": i.arma, "dano": maxi(roundi(i.dano * p.splash_factor), 1)})
	return novos


static func ao_eliminar(por: Combatente) -> void:
	var e := por.estado
	var p := Forja.passiva(e.arma_atual().get("passive", ""))
	if p.has("kill_heal") and e.vivo():
		e.curar(p.kill_heal)
		e.encher_pente()
