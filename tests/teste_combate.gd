extends BaseTeste
## Casos de aprovação do Marco 1, sem cena.

const F := Vector3.FORWARD
const T := Vector3.BACK


func _dupla(dist: float, arma := 0, frente_b := T) -> Array:
	return [participante(Vector3.ZERO, F, arma), participante(F * dist, frente_b)]


func test_quatro_golpes_de_espada() -> void:
	var ps := _dupla(1.5)
	for i in 3:
		igual(golpe(ps).size(), 1, "golpe %d acerta uma vez" % (i + 1))
		certo(ps[1].estado.vivo(), "vivo após %d golpes" % (i + 1))
	golpe(ps)
	certo(not ps[1].estado.vivo(), "cai no quarto golpe")


func test_tres_golpes_de_martelo() -> void:
	var ps := _dupla(2.2, 1)
	golpe(ps); golpe(ps)
	certo(ps[1].estado.vivo(), "vivo após dois")
	golpe(ps)
	certo(not ps[1].estado.vivo(), "cai no terceiro")


func test_guarda_frontal_13_e_23() -> void:
	igual(golpe(_dupla(1.5), 0, ve_tudo, [1])[0].dano, 13, "espada na guarda")
	igual(golpe(_dupla(1.5, 1), 0, ve_tudo, [1])[0].dano, 23, "martelo na guarda")


func test_golpe_por_tras_da_guarda() -> void:
	igual(golpe(_dupla(1.5, 0, F), 0, ve_tudo, [1])[0].dano, 25, "guarda não cobre as costas")


func test_bordas_da_guarda() -> void:
	certo(Regras.guarda_cobre(Vector3.ZERO, F, F.rotated(Vector3.UP, deg_to_rad(59)), 120), "59° coberto")
	certo(not Regras.guarda_cobre(Vector3.ZERO, F, F.rotated(Vector3.UP, deg_to_rad(61)), 120), "61° descoberto")


func test_erro_por_distancia() -> void:
	igual(golpe(_dupla(2.2)).size(), 0, "espada não alcança 2,2 m")
	igual(golpe(_dupla(2.2, 1)).size(), 1, "martelo alcança 2,2 m")
	igual(golpe(_dupla(2.6, 1)).size(), 0, "martelo não alcança 2,6 m")


func test_erro_por_arco() -> void:
	for caso in [[49.0, 1], [51.0, 0]]:
		var ps := _dupla(1.5)
		ps[1].pos = F.rotated(Vector3.UP, deg_to_rad(caso[0])) * 1.5
		igual(golpe(ps).size(), caso[1], "alvo a %s°" % caso[0])


func test_sem_linha_de_visao() -> void:
	igual(golpe(_dupla(1.5), 0, ve_nada).size(), 0, "parede bloqueia")


func test_um_acerto_por_alvo_por_execucao() -> void:
	# arma de área (martelo, espaço 1): os dois alvos no arco, um acerto em cada
	var ps := _dupla(1.5, 1)
	ps.append(participante(F * 1.4 + Vector3(0.5, 0, 0), T))
	certo(Regras.em_area(ps[0].estado.arma_atual()), "o martelo é de área")
	var imps := golpe(ps)
	igual(imps.size(), 2, "dois alvos, um acerto em cada")
	igual(imps.map(func(x): return x.alvo).filter(func(x): return x == 1).size(), 1, "nenhum alvo acertado duas vezes")


## Marco 7: espada, adaga e afins acertam um alvo só por golpe — o mais centrado; empatando, o mais perto.
func test_alvo_unico() -> void:
	var ps := _dupla(1.5)
	certo(not Regras.em_area(ps[0].estado.arma_atual()), "a espada é de alvo único")
	ps.append(participante(F * 1.4 + Vector3(0.5, 0, 0), T))
	var imps := golpe(ps)
	igual(imps.size(), 1, "dois no arco, só um acerto")
	igual(imps[0].alvo if not imps.is_empty() else -1, 1, "acerta o que está bem à frente, não o do lado")
	# o do lado sozinho no arco: aí é ele que leva
	ps = [participante(Vector3.ZERO, F), participante(F * 1.4 + Vector3(0.5, 0, 0), T)]
	igual(golpe(ps).size(), 1, "sozinho no arco, leva o golpe")
	# todo martelo, machado e marreta do catálogo é de área; espadas, adagas, punhos e escudos, de alvo único
	for w in catalogo().lista("weapons"):
		if w.kind != "melee":
			continue
		var pesada: bool = ["martelo", "marreta", "machado"].any(func(x): return String(w.id).contains(x))
		igual(Regras.em_area(w), pesada, "área ou alvo único: " + String(w.id))


func test_comandos_recusados_durante_o_golpe() -> void:
	var ps := _dupla(5.0)
	passo(ps, {0: intencao({"atacar": true})})
	igual(ps[0].estado.fase, EstadoCombate.Fase.PREPARO, "em preparo")
	passo(ps, {0: intencao({"trocar": 1, "guardar": true, "esquivar": true})})
	igual(ps[0].estado.espaco, 0, "troca recusada")
	igual(ps[0].estado.fase, EstadoCombate.Fase.PREPARO, "guarda e esquiva recusadas")
	for i in 60:
		passo(ps)
	certo(ps[0].estado.livre(), "não ficou travado")
	passo(ps, {0: intencao({"trocar": 1})})
	igual(ps[0].estado.espaco, 1, "troca aceita no estado livre")


func test_tempos_do_golpe() -> void:
	# Marco 1: espada 0,3 + 0,1 + 0,35 s = 45 passos; martelo 81. No Marco 7 a recuperação do corpo a corpo ficou mais
	# curta (combat.recovery_factor, pedido do autor); o preparo e a janela ativa são os mesmos.
	var cb: Dictionary = catalogo().dados.combat
	var esp := catalogo().arma("weapon.espada")
	var mar := catalogo().arma("weapon.martelo")
	igual([esp.windup_s, esp.active_s, esp.recovery_s], [0.3, 0.1, 0.35], "tempos da espada no catálogo")
	for caso in [[0, roundi((esp.windup_s + esp.active_s + esp.recovery_s * cb.recovery_factor) * 60.0)], [1, roundi((mar.windup_s + mar.active_s + mar.recovery_s * cb.recovery_factor) * 60.0)]]:
		var ps := _dupla(9.0, caso[0])
		var n := 0
		passo(ps, {0: intencao({"atacar": true})})
		n += 1
		while ps[0].estado.em_golpe():
			passo(ps)
			n += 1
		perto(n, caso[1], 1, "passos do golpe completo da arma %d" % caso[0])


func test_empate() -> void:
	var ps := _dupla(1.5)
	ps[0].estado.vida = 20
	ps[1].estado.vida = 20
	var caidos := []
	for n in 40:
		caidos.append_array(passo(ps, {0: intencao({"atacar": n == 0}), 1: intencao({"atacar": n == 0})}).caidos)
	igual(caidos, [0, 1], "os dois caem no mesmo passo")


func test_soltar_guarda_volta_ao_livre() -> void:
	var ps := _dupla(9.0)
	passo(ps, {0: intencao({"guardar": true})})
	igual(ps[0].estado.fase, EstadoCombate.Fase.GUARDA, "em guarda")
	passo(ps, {0: intencao({"guardar": true, "atacar": true})})
	igual(ps[0].estado.fase, EstadoCombate.Fase.GUARDA, "ataque recusado em guarda")
	passo(ps)
	certo(ps[0].estado.livre(), "livre ao soltar")


func test_recarga_da_esquiva() -> void:
	var ps := _dupla(9.0)
	var inicios := []
	for n in 130:
		var antes: int = ps[0].estado.fase
		passo(ps, {0: intencao({"esquivar": true, "mover": F})})
		if antes != EstadoCombate.Fase.ESQUIVA and ps[0].estado.fase == EstadoCombate.Fase.ESQUIVA:
			inicios.append(n)
	var n := roundi(catalogo().dados.combat.dodge_cooldown_s * 60.0)      # 1 s no Marco 1; 0,75 s no Marco 7
	igual(inicios, [0, n, 2 * n], "recarga da esquiva entre inícios")


func test_catalogo_nao_muda_em_combate() -> void:
	var c := catalogo()
	var antes := JSON.stringify(c.dados)
	var a := EstadoCombate.new(c.ator("actor.duelista"), c)
	var b := EstadoCombate.new(c.ator("actor.duelista"), c)
	a.receber_dano(60)
	igual(b.vida, 100, "cópias independentes")
	igual(JSON.stringify(c.dados), antes, "registro original intacto")
