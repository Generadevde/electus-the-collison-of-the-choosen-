extends BaseTeste
## Marco 7, sessão 2: golpe pesado, fôlego, guarda que quebra, recuperação mais curta e alcance maior das magias.

const F := Vector3.FORWARD
const T := Vector3.BACK


func _cb() -> Dictionary:
	return catalogo().dados.combat


## Segura o botão desde o início; devolve os impactos do golpe e quantos passos ficou no preparo.
func _golpe_segurado(ps: Array, segurar_passos: int, guardas := []) -> Dictionary:
	var imps := []
	var preparo := 0
	for n in 300:
		var ints := {}
		for g in guardas:
			ints[g] = intencao({"guardar": true})
		ints[0] = intencao({"atacar": n == 0, "atacando": n < segurar_passos})
		var r := passo(ps, ints)
		imps.append_array(r.impactos)
		if ps[0].estado.fase == EstadoCombate.Fase.PREPARO:
			preparo += 1
		if n > 0 and ps[0].estado.fase == EstadoCombate.Fase.LIVRE:
			break
	return {"impactos": imps, "preparo": preparo}


func test_clique_rapido_e_golpe_normal() -> void:
	var ps := [participante(Vector3.ZERO, F), participante(F * 1.5, T)]
	var r := _golpe_segurado(ps, 3)
	igual(r.impactos.size(), 1, "um acerto")
	igual(r.impactos[0].dano if r.impactos else -1, 25, "dano normal da espada")
	certo(not ps[0].estado.pesado, "não saiu pesado")
	perto(r.preparo, roundi(0.3 * 60), 1, "preparo de sempre")
	perto(ps[0].estado.folego, _cb().stamina_max, 0.01, "golpe normal não gasta fôlego")


func test_segurar_sai_golpe_pesado() -> void:
	var cb := _cb()
	var ps := [participante(Vector3.ZERO, F), participante(F * 1.5, T)]
	var r := _golpe_segurado(ps, 400)
	certo(ps[0].estado.pesado, "saiu pesado")
	igual(r.impactos.size(), 1, "um acerto")
	igual(r.impactos[0].dano if r.impactos else -1, roundi(25 * cb.heavy_damage_factor), "dano multiplicado")
	perto(r.preparo, roundi((0.3 + cb.heavy_charge_s) * 60), 1, "preparo mais a carga")
	certo(ps[0].estado.folego < cb.stamina_max - cb.heavy_stamina + 0.5, "o pesado gasta fôlego")
	# soltar no meio da carga: sai normal, na hora em que soltou
	ps = [participante(Vector3.ZERO, F), participante(F * 1.5, T)]
	r = _golpe_segurado(ps, 25)
	certo(not ps[0].estado.pesado, "soltou antes de carregar: normal")
	perto(r.preparo, 25, 1, "o golpe sai quando solta")
	igual(r.impactos[0].dano if r.impactos else -1, 25, "dano normal")
	# sem fôlego não carrega
	ps = [participante(Vector3.ZERO, F), participante(F * 1.5, T)]
	ps[0].estado.folego = cb.heavy_stamina - 1
	r = _golpe_segurado(ps, 400)
	certo(not ps[0].estado.pesado, "sem fôlego, sem golpe pesado")


func test_guarda_gasta_folego_e_quebra() -> void:
	var cb := _cb()
	var ps := [participante(Vector3.ZERO, F), participante(F * 1.5, T)]
	var imps := golpe(ps, 0, ve_tudo, [1])
	certo(imps.size() == 1 and imps[0].guardado, "aparou na guarda")
	perto(ps[1].estado.folego, cb.stamina_max - 25 * cb.guard_stamina_factor, 0.01, "aparar gasta fôlego conforme o dano")
	# sem fôlego: a guarda quebra, o golpe entra inteiro e o defensor fica atordoado
	ps = [participante(Vector3.ZERO, F), participante(F * 1.5, T)]
	ps[1].estado.folego = 5.0
	imps = golpe(ps, 0, ve_tudo, [1])
	certo(imps.size() == 1 and not imps[0].guardado and imps[0].quebrou, "guarda quebrada")
	igual(ps[1].estado.vida, 75, "dano inteiro")
	certo(ps[1].estado.atordoado_s > 0.0, "atordoado")
	igual(ps[1].estado.guardas_quebradas, 1, "contou a quebra")
	certo(not ps[1].estado.esquivar(F), "atordoado não esquiva")
	# o golpe pesado quebra uma guarda que aguentaria o normal
	ps = [participante(Vector3.ZERO, F), participante(F * 1.5, T)]
	ps[1].estado.folego = 30.0
	var r := _golpe_segurado(ps, 400, [1])
	certo(r.impactos.size() == 1 and r.impactos[0].quebrou, "pesado quebra a guarda com 30 de fôlego")


func test_folego_esquiva_e_volta() -> void:
	var cb := _cb()
	var ps := [participante(Vector3.ZERO, F), participante(F * 9, T)]
	var e: EstadoCombate = ps[0].estado
	certo(e.esquivar(F), "esquiva")
	perto(e.folego, cb.stamina_max - cb.dodge_stamina, 0.01, "esquiva gasta fôlego")
	e.folego = cb.dodge_stamina - 1
	e.desde_esquiva = 99.0
	e.fase = EstadoCombate.Fase.LIVRE
	certo(not e.esquivar(F), "sem fôlego, sem esquiva")
	igual(e.ultima_recusa, "sem fôlego", "motivo")
	var antes := e.folego
	for n in roundi(cb.stamina_delay_s * 60) - 2:
		passo(ps)
	perto(e.folego, antes, 0.01, "espera um pouco antes de voltar")
	for n in 120:
		passo(ps)
	certo(e.folego > antes + cb.stamina_regen * 1.5, "o fôlego volta parado")


func test_recuperacao_mais_curta_so_no_corpo_a_corpo() -> void:
	var cb := _cb()
	var ps := [participante(Vector3.ZERO, F)]
	var e: EstadoCombate = ps[0].estado
	perto(e.recuperacao(catalogo().arma("weapon.espada")), 0.35 * cb.recovery_factor, 0.0001, "espada")
	for w in catalogo().lista("weapons"):
		if w.kind == "projectile":
			perto(e.recuperacao(w), w.recovery_s, 0.0001, "tiro mantém o ritmo: " + String(w.id))
			break
	certo(cb.recovery_factor < 1.0 and cb.attack_move_factor > 0.4 and cb.dodge_cooldown_s < 1.0, "mais rápido que no Marco 1")


func test_magias_alcancam_mais_longe() -> void:
	var mg: Dictionary = catalogo().dados.magic
	var esperado := {"form.projetil": 60, "form.area": 30, "form.chuva": 38, "form.parede": 20, "form.armadilha": 14}
	for f in mg.forms:
		if esperado.has(f.id):
			igual(f.base.reach_m[1], esperado[f.id], "alcance de " + String(f.id))
	var orbe := {}
	for s in catalogo().lista("spells"):
		if s.id == "spell.orbe":
			orbe = s
	igual(orbe.projectile.reach_m if orbe else -1, 60, "a Orbe vai a 60 m")
