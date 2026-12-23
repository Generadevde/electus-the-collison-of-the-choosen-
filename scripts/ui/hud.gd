class_name Hud
extends CanvasLayer
## HUD conforme 04_Gameplay_Magico: vida acima da proteção embaixo à esquerda, mira no centro,
## equipamento à direita, zona e sobreviventes no topo. O que não se aplica fica oculto.

var partida: MatchController
var _raiz: Control
var _vida: ProgressBar
var _vida_txt: Label
var _prot: ProgressBar
var _folego: ProgressBar      ## fôlego: correr, esquivar, golpe pesado e aparar na guarda
var _prot_txt: Label
var _prot_linha: Control
var _armas: Array = []
var _utils: Array = []
var _caixa_utils: Control
var _topo: PanelContainer
var _zona_fechando := false
var _topo_txt: Label
var _topo_barra: ProgressBar
var _sobrev: PanelContainer
var _sobrev_txt: Label
var _avisos: VBoxContainer
var _dica: PanelContainer
var _dica_txt: Label
var _uso: ProgressBar
var _obs: PanelContainer
var _obs_txt: Label
var _resultado: PanelContainer
var _pausa: PanelContainer
var _aviso_ms := 0
var _clima := ""
var _dano: ColorRect
var _mira: Mira
var _forca_dano := 0.0
var minimapa: Minimapa
var _escolha: EscolhaInicio


func montar(p: MatchController) -> void:
	partida = p
	process_mode = Node.PROCESS_MODE_ALWAYS
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.theme = Estilo.tema()
	add_child(_raiz)
	_dano = ColorRect.new()
	_dano.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/ui/vinheta.gdshader")
	_dano.material = mat
	_raiz.add_child(_dano)
	_montar_vida()
	_montar_equipamento()
	_montar_magias()
	_mira = Mira.new()
	_mira.set_anchors_preset(Control.PRESET_CENTER)
	_raiz.add_child(_mira)
	_montar_topo()
	_montar_centro()
	minimapa = Minimapa.new()
	minimapa.partida = p
	minimapa.position = Vector2(22, 22)
	_raiz.add_child(minimapa)
	partida.rodada_iniciada.connect(_ao_iniciar)
	partida.rodada_terminada.connect(_ao_terminar)
	partida.aviso.connect(avisar)
	partida.rodada_terminada.connect(func(_v):
		if partida.jogador and partida.lado_vencedor >= 0:
			Sons.interface("vitoria" if partida.venceu(partida.jogador) else "derrota", -2.0))
	partida.resolver.eliminado.connect(func(_q, por):
		if por and por == partida.jogador:
			Sons.interface("eliminacao"))
	partida.onda_iniciada.connect(func(_n): Sons.interface("onda"))
	partida.pedir_inicio.connect(func():
		if _escolha:
			return
		if _resultado:
			_resultado.queue_free()
			_resultado = null
		PlayerInput.mouse_livre = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_escolha = EscolhaInicio.new()
		_raiz.add_child(_escolha)
		_escolha.montar(partida.arena.mapa)
		_escolha.escolhido.connect(func(p):
			_escolha.queue_free()
			_escolha = null
			partida.comecar_em(p)))
	partida.resolver.impacto.connect(func(a, _b, _d, g): if a and a == partida.jogador: _mira.acertou(g))


func _ancorar(c: Control, preset: int, margem := 22) -> void:
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, margem)
	var dir := [Control.PRESET_BOTTOM_RIGHT, Control.PRESET_TOP_RIGHT]
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if preset in dir else (Control.GROW_DIRECTION_END if preset in [Control.PRESET_TOP_LEFT, Control.PRESET_BOTTOM_LEFT] else Control.GROW_DIRECTION_BOTH)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if preset in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_BOTTOM] else (Control.GROW_DIRECTION_BOTH if preset == Control.PRESET_CENTER else Control.GROW_DIRECTION_END)
	_raiz.add_child(c)


func _montar_vida() -> void:
	var v := VBoxContainer.new()
	for k in 2:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 12)
		var ic := Estilo.rotulo("✚" if k == 0 else "⛨", 22, Color(0.5, 0.95, 0.7) if k == 0 else Color(0.5, 0.72, 1.0))
		ic.custom_minimum_size.x = 26
		linha.add_child(ic)
		var b := Estilo.barra(Color(0.18, 0.78, 0.47) if k == 0 else Color(0.27, 0.53, 0.92), Vector2(230, 20 if k == 0 else 15))
		linha.add_child(b)
		var t := Estilo.rotulo("", 18)
		t.custom_minimum_size.x = 96
		linha.add_child(t)
		v.add_child(linha)
		if k == 0:
			_vida = b
			_vida_txt = t
		else:
			_prot = b
			_prot_txt = t
			_prot_linha = linha
	var lf := HBoxContainer.new()
	lf.add_theme_constant_override("separation", 12)
	var icf := Estilo.rotulo("≋", 18, Color(1.0, 0.85, 0.35))
	icf.custom_minimum_size.x = 26
	lf.add_child(icf)
	_folego = Estilo.barra(Color(0.95, 0.78, 0.25), Vector2(230, 7))
	lf.add_child(_folego)
	v.add_child(lf)
	_ancorar(Estilo.painel([v]), Control.PRESET_BOTTOM_LEFT)


func _espaco(tecla: String) -> Dictionary:
	var q := PanelContainer.new()
	q.custom_minimum_size = Vector2(88, 88)
	var c := Control.new()
	q.add_child(c)
	var img := TextureRect.new()
	img.set_anchors_preset(Control.PRESET_FULL_RECT)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	c.add_child(img)
	var t := Estilo.rotulo(tecla, 15, Color(0.75, 0.8, 0.82))
	c.add_child(t)
	var n := Estilo.rotulo("", 17)
	n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	n.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	n.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.add_child(n)
	return {"quadro": q, "img": img, "num": n}


var _nome_arma: Label
var _info_arma: Label
var _magias: Array = []
var _caixa_magias: PanelContainer
var _energia: ProgressBar
var _energia_txt: Label


func _montar_equipamento() -> void:
	var v := VBoxContainer.new()
	_nome_arma = Estilo.rotulo("", 18)
	_nome_arma.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_nome_arma)
	_info_arma = Estilo.rotulo("", 16, Color(0.8, 0.86, 0.88))
	_info_arma.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_info_arma)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	for i in 2:
		var e := _espaco(str(i + 1))
		linha.add_child(e.quadro)
		_armas.append(e)
	var lu := HBoxContainer.new()
	lu.add_theme_constant_override("separation", 8)
	lu.add_child(VSeparator.new())
	for i in 2:
		var e := _espaco(str(i + 3))
		lu.add_child(e.quadro)
		_utils.append(e)
	_caixa_utils = lu
	linha.add_child(lu)
	v.add_child(linha)
	_ancorar(Estilo.painel([v]), Control.PRESET_BOTTOM_RIGHT)


## Q, F e G com recarga, e a energia. Fica acima do equipamento.
func _montar_magias() -> void:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 8)
	for i in 3:
		var ic := IconeMagia.new()
		ic.tecla = ["Q", "F", "G"][i]
		l.add_child(ic)
		_magias.append(ic)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_energia_txt = Estilo.rotulo("", 18)
	v.add_child(_energia_txt)
	_energia = Estilo.barra(Estilo.DESTAQUE, Vector2(120, 10))
	v.add_child(_energia)
	l.add_child(v)
	_caixa_magias = Estilo.painel([l])
	_ancorar(_caixa_magias, Control.PRESET_BOTTOM_RIGHT)
	_caixa_magias.offset_bottom = -180
	_caixa_magias.offset_top = -180


func _montar_topo() -> void:
	var v := VBoxContainer.new()
	_topo_txt = Estilo.rotulo("", 20)
	_topo_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_topo_txt)
	_topo_barra = Estilo.barra(Estilo.DESTAQUE, Vector2(360, 8))
	v.add_child(_topo_barra)
	_topo = Estilo.painel([v])
	_ancorar(_topo, Control.PRESET_CENTER_TOP)
	_sobrev_txt = Estilo.rotulo("", 20)
	_sobrev = Estilo.painel([_sobrev_txt])
	_ancorar(_sobrev, Control.PRESET_TOP_RIGHT)
	_avisos = VBoxContainer.new()
	_avisos.alignment = BoxContainer.ALIGNMENT_BEGIN
	_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ancorar(_avisos, Control.PRESET_TOP_RIGHT)
	_avisos.offset_top = 84


func _montar_centro() -> void:
	_dica_txt = Estilo.rotulo("", 20)
	_dica = Estilo.painel([_dica_txt])
	_ancorar(_dica, Control.PRESET_CENTER_BOTTOM, 190)
	_uso = Estilo.barra(Estilo.DESTAQUE, Vector2(220, 12))
	_uso.max_value = 1.0
	_uso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ancorar(_uso, Control.PRESET_CENTER_BOTTOM, 160)
	_obs_txt = Estilo.rotulo("", 20)
	_obs = Estilo.painel([_obs_txt])
	_ancorar(_obs, Control.PRESET_CENTER_BOTTOM, 24)


## Linha curta no canto que some sozinha.
func avisar(txt: String) -> void:
	if Time.get_ticks_msec() - _aviso_ms > 350:   # um toque por mensagem, sem metralhar quando chegam juntas
		_aviso_ms = Time.get_ticks_msec()
		Sons.interface("mensagem", -6.0)
	var r := Estilo.rotulo(txt, 17)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_theme_constant_override("outline_size", 6)
	r.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_avisos.add_child(r)
	if _avisos.get_child_count() > 5:
		_avisos.get_child(0).queue_free()
	var tw := r.create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(r, "modulate:a", 0.0, 0.6)
	tw.tween_callback(r.queue_free)


func _ao_iniciar(_n: int) -> void:
	Sons.interface("largada", -4.0)
	if _resultado:
		_resultado.queue_free()
		_resultado = null
	PlayerInput.mouse_livre = false
	var c := partida.jogador
	if c == null and Sessao.config.so_bots and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if c:
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		c.atingido.connect(func(_d, _g, _p): _forca_dano = 1.0)


static func tempo_txt(s: float) -> String:
	return "%02d:%02d" % [int(s) / 60, int(s) % 60]


func _ao_terminar(v: Combatente) -> void:
	if partida.jogador and not partida.em_ciclo and DisplayServer.get_name() != "headless":
		var r := partida.rodada
		await get_tree().create_timer(MatchController.LENTA_S, true, false, true).timeout
		if partida.rodada != r or not partida.terminou:
			return
	var titulo := "Empate"
	var cor := Color(1, 0.85, 0.5)
	if v and partida.venceu(partida.jogador):
		titulo = "Vitória"
		cor = Color(0.45, 0.95, 0.65)
	elif v and partida.jogador:
		titulo = "Derrota"
		cor = Color(1.0, 0.5, 0.42)
	elif v:
		titulo = partida.nome_lado(partida.lado_vencedor) + " venceu"
	if not partida.fim_da_serie:
		titulo += " na rodada %d" % partida.rodada
	var cx := VBoxContainer.new()
	cx.add_theme_constant_override("separation", 12)
	var t := Estilo.rotulo(titulo, 56, cor)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cx.add_child(t)
	if partida.tem_ondas():
		titulo = "Vocês resistiram" if partida.lado_vencedor == 0 else "A horda venceu" if partida.lado_vencedor == 1 else titulo
		t.text = titulo
	if partida.config.equipes > 0 or partida.config.rodadas > 0:
		var sub := Estilo.rotulo(_placar_txt(), 24)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cx.add_child(sub)
	if partida.placar.size() > 2:
		cx.add_child(_tabela())
	var g := partida.recompensa
	if not g.is_empty():
		var txt := "+%d XP   ·   Nível %d" % [g.xp, g.nivel]
		if g.subiu:
			txt = "Subiu para o nível %d!   +%d XP" % [g.nivel, g.xp]
		for c in g.conquistas:
			txt += "\nConquista: " + c
		var rx := Estilo.rotulo(txt, 22, Estilo.DESTAQUE)
		rx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cx.add_child(rx)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 14)
	if not partida.relato.is_empty():
		var novo: String = "fama" if Array(partida.relato).any(func(x): return x.begins_with("Agora você é")) else "moedas" if Array(partida.relato).any(func(x): return x.begins_with("+")) else ""
		if novo != "":  # depois da fanfarra de vitória
			get_tree().create_timer(1.6, true, false, true).timeout.connect(func(): Sons.interface(novo))
		for x in partida.relato:
			var rl := Estilo.rotulo(x, 22, Color(0.98, 0.82, 0.42))
			rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cx.add_child(rl)
	if not partida.config.mundo or not partida.fim_da_serie:
		linha.add_child(Estilo.botao("Jogar de novo  (Enter)" if partida.fim_da_serie else "Próxima rodada  (Enter)", func(): partida.iniciar_rodada(partida.fim_da_serie)))
	if not partida.config.mundo or partida.fim_da_serie:
		linha.add_child(Estilo.botao(_nome_volta("Menu"), _ir_menu))
	cx.add_child(linha)
	_resultado = Estilo.painel([cx])
	_resultado.mouse_filter = Control.MOUSE_FILTER_STOP
	_resultado.custom_minimum_size.x = 620
	_ancorar(_resultado, Control.PRESET_CENTER_TOP, 120)
	PlayerInput.mouse_livre = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Placar em uma linha: rodadas da série, pontos por lado ou líder e tempo.
func _placar_txt() -> String:
	var c := partida.config
	var t := PackedStringArray()
	var conta := func(d: Dictionary, l: int) -> int: return d.get(l, 0)
	if partida.tem_ondas():
		var total: int = c.ondas.list.size()
		var falta := partida.proxima_onda_em()
		if total > 1:
			t.append("Onda %d de %d" % [partida.onda + int(falta >= 0.0 and not partida.terminou), total])
		if falta >= 0.0 and not partida.terminou:
			t.append("começa em %d" % ceili(falta))
		elif not partida.terminou:
			var ch := partida.chefe()
			var n := partida.vivos().filter(func(x): return partida.lado(x) == 1).size()
			t.append(ch.estado.nome if ch else "%d adversário%s" % [n, "" if n == 1 else "s"])
		if c.tempo > 0.0:
			t.append(tempo_txt(maxf(c.tempo - partida.duracao, 0.0)))
		return "   ·   ".join(t)
	if c.equipes > 0 or c.participantes == 2:
		var fonte: Dictionary = partida.pontos if c.vitoria == "score" else partida.serie
		if c.vitoria == "score" or c.rodadas > 0:
			var lados: int = c.equipes if c.equipes > 0 else 2
			t.append(" × ".join(range(lados).map(func(l): return "%s %d" % [partida.nome_lado(l).trim_prefix("Equipe "), conta.call(fonte, l)])))
	elif c.vitoria == "score":
		var eu := partida.em_foco()
		var lider: int = partida.pontos.values().max() if not partida.pontos.is_empty() else 0
		if eu:
			t.append("%s  %d" % [eu.estado.nome, conta.call(partida.pontos, partida.lado(eu))])
		t.append("Líder  %d" % lider)
	if c.vitoria == "score" and c.pontos > 0:
		t.append("até %d" % c.pontos)
	if c.rodadas > 0:
		t.insert(0, "Rodada %d" % partida.rodada)
	if c.tempo > 0.0:
		t.append(tempo_txt(maxf(c.tempo - partida.duracao, 0.0)))
	return "   ·   ".join(t)


func _tabela() -> Control:
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 34)
	g.add_theme_constant_override("v_separation", 4)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for x in ["", "Nome", "Eliminações", "Dano", "Quedas" if partida.config.retorno > 0.0 else "Tempo"]:
		g.add_child(Estilo.rotulo(x, 16, Color(0.6, 0.68, 0.7)))
	var linhas := partida.placar.values()
	linhas.sort_custom(func(a, b): return a.posicao < b.posicao)
	var n := 0
	for l in linhas:
		n += 1
		var eu: bool = partida.jogador != null and l.uid == partida.jogador.estado.uid
		if n > 8 and not eu:
			continue
		var cor: Color = Estilo.DESTAQUE if eu else MatchController.CORES_EQUIPE[l.equipe].lightened(0.35) if l.equipe >= 0 else Color(0.93, 0.95, 0.95)
		for x in ["%dº" % l.posicao, l.nome, str(l.eliminacoes), str(l.dano), str(l.quedas) if partida.config.retorno > 0.0 else tempo_txt(l.tempo)]:
			g.add_child(Estilo.rotulo(x, 19, cor))
	return g


func _nome_volta(sem: String) -> String:
	return sem if Sessao.volta == "" else "Voltar ao mundo" if partida.config.mundo or partida.config.salao else "Voltar ao editor"


func _ir_menu() -> void:
	if partida.ao_sair.is_valid():
		partida.ao_sair.call()
	elif partida.config.mundo:
		Jornada.concluir(false)  # sair no meio conta como derrota; se já acabou, não muda nada
	partida.registrar()
	Engine.time_scale = 1.0
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var para: String = Sessao.volta if Sessao.volta != "" else "res://scenes/Menu.tscn"
	Sessao.volta = ""
	Dados.recarregar()
	get_tree().change_scene_to_file(para)


func pausar(sim: bool) -> void:
	if _pausa:
		_pausa.queue_free()
		_pausa = null
	get_tree().paused = sim
	PlayerInput.mouse_livre = sim or partida.terminou
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if PlayerInput.mouse_livre else Input.MOUSE_MODE_CAPTURED
	if not sim:
		return
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var t := Estilo.rotulo("Pausa", 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(Estilo.botao("Continuar", pausar.bind(false)))
	var climas := [["Como começou", ""]] + Dados.catalogo.lista("weathers").map(func(w): return [w.name, w.id])
	v.add_child(Estilo.escolha("Clima", climas, _clima, func(x):
		_clima = x
		partida.arena.clima.definir(Clima.resolver(Dados.catalogo, partida.arena.mapa, {"base": x} if x != "" else partida.config.get("clima", {})), true)))
	if not partida.config.mundo:
		v.add_child(Estilo.botao("Recomeçar", func(): pausar(false); partida.iniciar_rodada()))
	v.add_child(Estilo.botao("Abrir o mapa do mundo" if partida.titulo != "" else "Desistir da luta (conta como derrota)" if partida.config.mundo and not partida.terminou else _nome_volta("Sair para o menu"), _ir_menu))
	var teclas := Estilo.rotulo(texto_teclas(), 16, Color(0.65, 0.72, 0.74))
	teclas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(teclas)
	_pausa = Estilo.painel([v])
	_pausa.mouse_filter = Control.MOUSE_FILTER_STOP
	_ancorar(_pausa, Control.PRESET_CENTER)


## Ajuda das teclas, com as teclas que o jogador escolheu nas Configurações.
static func texto_teclas() -> String:
	var n := func(a: String) -> String: return Entrada.nome(a)
	return "%s%s%s%s andar · %s correr · %s pular · %s agachar · %s esquivar · botão esquerdo atacar (segure: golpe pesado) · direito guardar ou mirar\n%s %s %s magias · %s %s armas · %s %s utilitários · %s apanhar ou falar · %s largar · %s placar e mochila · %s minimapa (PgUp PgDn aproxima) · + − zoom · %s primeira pessoa\nObservando: clique troca · %s câmera livre · %s assumir ou devolver um bot" % [
		n.call("mover_frente"), n.call("mover_esquerda"), n.call("mover_tras"), n.call("mover_direita"), n.call("correr"), n.call("pular"),
		n.call("agachar"), n.call("esquivar"), n.call("magia_1"), n.call("magia_2"), n.call("magia_3"), n.call("arma_1"), n.call("arma_2"),
		n.call("util_1"), n.call("util_2"), n.call("apanhar"), n.call("descartar"), n.call("placar"), n.call("mapa"), n.call("primeira_pessoa"),
		n.call("camera_livre"), n.call("assumir")]


func _unhandled_input(ev: InputEvent) -> void:
	if partida == null:
		return
	if ev.is_action_pressed("soltar_mouse") and _escolha:
		_ir_menu()
	elif ev.is_action_pressed("soltar_mouse"):
		pausar(not get_tree().paused)
	elif ev.is_action_pressed("mapa"):
		Preferencias.definir("minimapa", not Preferencias.obter("minimapa"))
	elif ev.is_action_pressed("mapa_mais"):
		minimapa.zoom(0.75)
	elif ev.is_action_pressed("mapa_menos"):
		minimapa.zoom(1.33)


var _trevas: ColorRect


## Sombra no jogador: a tela fecha em volta, como a visão dos bots.
func _escurecer(delta: float) -> void:
	var j := partida.jogador
	var alvo := 1.0 if is_instance_valid(j) and j.estado.vivo() and j.estado.cego_s > 0.0 else 0.0
	if _trevas == null:
		if alvo == 0.0:
			return
		_trevas = ColorRect.new()
		_trevas.set_anchors_preset(Control.PRESET_FULL_RECT)
		_trevas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/ui/trevas.gdshader")
		_trevas.material = m
		_dano.get_parent().add_child(_trevas)
		_dano.get_parent().move_child(_trevas, 0)
		_trevas.set_meta("f", 0.0)
	var f: float = move_toward(_trevas.get_meta("f"), alvo, delta * 2.5)
	_trevas.set_meta("f", f)
	_trevas.visible = f > 0.0
	(_trevas.material as ShaderMaterial).set_shader_parameter("forca", f)


var _tab: Control
var _tab_em := 0.0


## Tab segurado: placar da partida e o que o jogador leva (armas, utilitários, magias, traje).
func _placar_tab(delta: float) -> void:
	var quer := Input.is_action_pressed("placar") and not get_tree().paused and not partida.terminou
	if not quer:
		if _tab:
			_tab.queue_free()
			_tab = null
		return
	_tab_em -= delta
	if _tab and _tab_em > 0.0:
		return
	_tab_em = 0.5
	if _tab:
		_tab.queue_free()
	_tab = painel_tab()
	_ancorar(_tab, Control.PRESET_CENTER)


func painel_tab() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var t := Estilo.rotulo("Placar  ·  %s" % tempo_txt(partida.duracao), 26)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(_tabela())
	var c: Combatente = partida.jogador if is_instance_valid(partida.jogador) else partida.espectador.alvo if partida.espectador else null
	if c:
		v.add_child(HSeparator.new())
		v.add_child(Estilo.rotulo("Mochila de " + c.estado.nome, 22, Estilo.DESTAQUE))
		for l in mochila_linhas(c.estado):
			v.add_child(Estilo.rotulo(l, 18))
	return Estilo.painel([v])


## O que o combatente leva, em linhas de texto.
static func mochila_linhas(e: EstadoCombate) -> PackedStringArray:
	var r := PackedStringArray()
	var armas := []
	for i in e.armas.size():
		if not e.armas[i].is_empty():
			var a: Dictionary = e.armas[i]
			var extra := "  (%d no pente)" % e.pente[i] if a.has("mag") else ""
			armas.append("%d: %s%s%s" % [i + 1, a.name, extra, "  ← na mão" if i == e.espaco else ""])
	r.append("Armas — " + (", ".join(armas) if armas else "nenhuma"))
	var us := []
	for i in e.utils.size():
		if not e.utils[i].is_empty():
			us.append("%s × %d" % [e.utils[i].reg.name, e.utils[i].get("qtd", 1)])
	r.append("Utilitários — " + (", ".join(us) if us else "nenhum"))
	if not e.magias.is_empty():
		r.append("Magias — " + ", ".join(e.magias.map(func(m): return m.name)))
	if not e.itens_traje.is_empty():
		r.append("Traje — " + ", ".join(e.itens_traje.map(func(x): return x.get("name", "?"))))
	r.append("Vida %d/%d  ·  proteção %d  ·  fôlego %d" % [e.vida, e.vida_max, e.protecao, roundi(e.folego)])
	return r


func _process(delta: float) -> void:
	if partida == null:
		return
	_placar_tab(delta)
	_escurecer(delta)
	_forca_dano = move_toward(_forca_dano, 0.0, delta * 2.5)
	(_dano.material as ShaderMaterial).set_shader_parameter("forca", _forca_dano)
	var duelo: bool = partida.config.modo == "duelo"
	minimapa.visible = Preferencias.obter("minimapa") and not duelo
	_atualizar_topo(duelo)
	var c := partida.em_foco()
	_mira.visible = c != null and c == partida.jogador and c.estado.vivo()
	_obs.visible = c != null and c != partida.jogador and not partida.terminou
	if c == null:
		return
	if _obs.visible:
		_obs_txt.text = "%s\nclique troca  ·  %s câmera livre%s%s" % [Entrada.nome("camera_livre"), "Câmera livre (WASD, Espaço, Ctrl)" if partida.espectador.livre else "Observando " + c.estado.nome, "  ·  %s assumir" % Entrada.nome("assumir") if partida.config.assumir else "", "  ·  Enter: nova partida" if partida.jogador else ""]
	var falta := partida.volta_em(c)
	if falta >= 0.0 and not partida.terminou:
		_obs.visible = true
		_obs_txt.text = "Você volta em %d" % ceili(falta)
	var e := c.estado
	_vida.max_value = e.vida_max
	_vida.value = lerpf(_vida.value, e.vida, 1.0 - exp(-14.0 * delta))
	_vida_txt.text = "%d / %d" % [e.vida, e.vida_max]
	_prot_linha.visible = not duelo
	_prot.max_value = maxf(e.protecao_max, 1)
	_prot.value = lerpf(_prot.value, e.protecao, 1.0 - exp(-14.0 * delta))
	_prot_txt.text = "%d / %d" % [e.protecao, e.protecao_max]
	_folego.max_value = e.combate.stamina_max
	_folego.value = e.folego
	_folego.modulate = Color(1, 0.35, 0.3) if e.atordoado_s > 0.0 else Color.WHITE
	var am := e.arma_atual()
	_nome_arma.text = am.name
	_nome_arma.modulate = Color(Forja.raridade(am.rarity).color) if am.has("rarity") else Color.WHITE
	var partes := PackedStringArray()
	if am.has("mag") or e.armas[e.espaco].has("mag"):
		partes.append("recarregando %.1f s" % e.recarga_arma[e.espaco] if e.recarga_arma[e.espaco] > 0.0 else "%d / %d" % [e.pente[e.espaco], e.armas[e.espaco].mag])
	if e.armas[e.espaco].has("modes"):
		partes.append("Z: " + (Forja.dados().modes[am.mode].name if am.has("mode") else "normal"))
	for k in 2:
		var h := e.habilidade(k)
		if h != "":
			var falta_h: float = e.ativas_s.get(h, 0.0)
			partes.append("%s: %s%s" % ["V" if k == 0 else "C", Forja.achar("actives", h).name, " (%d s)" % ceili(falta_h) if falta_h > 0.0 else ""])
	_info_arma.text = "   ·   ".join(partes)
	_info_arma.visible = not partes.is_empty()
	_caixa_utils.visible = not duelo or partida.config.mundo
	for i in 2:
		_preencher(_armas[i], e.armas[i], i == e.espaco, 0)
		_preencher(_utils[i], e.utils[i].get("reg", {}), e.util_em_uso == i, e.utils[i].get("qtd", 0))
	_uso.visible = e.fase == EstadoCombate.Fase.USO
	if _uso.visible:
		_uso.value = e.progresso_fase()
	_caixa_magias.visible = not e.magias.is_empty()
	if _caixa_magias.visible:
		_energia.max_value = maxf(e.energia_max(), 1.0)
		_energia.value = e.energia
		_energia_txt.text = "%d / %d" % [e.energia, e.energia_max()]
		for i in 3:
			_magias[i].mostrar(e, i)
	_atualizar_dica(c)


func _preencher(q: Dictionary, reg: Dictionary, ativo: bool, n: int) -> void:
	q.img.texture = null if reg.is_empty() else ForjaVisual.icone(reg.build) if reg.has("build") else Estilo.icone(reg.get("model", ""))
	q.num.text = "×%d" % n if n > 1 else ""
	if q.get("ativo") != ativo:
		q.ativo = ativo
		q.quadro.add_theme_stylebox_override("panel", Estilo.quadro(ativo))


func _atualizar_topo(duelo: bool) -> void:
	var z := partida.resolver.zona
	if z and z.encolhendo != _zona_fechando:
		_zona_fechando = z.encolhendo
		if _zona_fechando:
			Sons.interface("zona")
	_topo_barra.visible = z != null and not z.terminou()
	var treino: bool = partida.config.modo == "treino"
	_topo.visible = duelo or z != null or treino or partida.titulo != ""
	_sobrev.visible = not duelo and not treino and partida.titulo == ""
	if partida.titulo != "":
		_topo_txt.text = partida.titulo
		return
	if treino:
		_topo_txt.text = "Campo de treinamento  ·  T: opções"
	var pl := _placar_txt()
	_sobrev.visible = _sobrev.visible and partida.config.retorno == 0.0
	if partida.tem_ondas():
		_sobrev_txt.text = "De pé: %d de %d" % [partida.vivos().filter(func(x): return partida.lado(x) == 0).size(), partida.config.participantes]
		var ch := partida.chefe()
		if ch:
			_topo_barra.visible = true
			_topo_barra.self_modulate = Color(1.0, 0.35, 0.28)
			_topo_barra.max_value = ch.estado.vida_max
			_topo_barra.value = ch.estado.vida
	elif partida.config.equipes > 0:
		var n := {}
		for v in partida.vivos():
			n[partida.lado(v)] = n.get(partida.lado(v), 0) + 1
		_sobrev_txt.text = "  ·  ".join(range(partida.config.equipes).map(func(l): return "%s %d" % [MatchController.NOMES_EQUIPE[l], n.get(l, 0)]))
	else:
		_sobrev_txt.text = "Sobreviventes: %d" % partida.vivos().size()
	if pl != "" and z == null:
		_topo.visible = true
		_topo_txt.text = pl
	elif duelo:
		_topo_txt.text = "Rodada %d" % partida.rodada
	elif z:
		if z.terminou():
			_topo_txt.text = "Zona final"
		else:
			_topo_txt.text = "%s  %s" % ["Zona em fechamento" if z.encolhendo else "A zona fecha em", tempo_txt(z.restante())]
			var f: Dictionary = z.dados.phases[z.fase]
			_topo_barra.max_value = f.shrink_s if z.encolhendo else f.wait_s
			_topo_barra.value = z.restante()
		if pl != "":
			_topo_txt.text += "\n" + pl
		var c := partida.em_foco()
		_topo_txt.modulate = Color(1.0, 0.45, 0.35) if c and c.estado.vivo() and z.fora(c.global_position) else Color.WHITE


func _atualizar_dica(c: Combatente) -> void:
	_dica.visible = false
	var loot := partida.resolver.loot
	if loot == null or c != partida.jogador or not c.estado.vivo():
		return
	var it := loot.mais_proximo(c)
	if it.is_empty():
		return
	_dica.visible = true
	var reg: Dictionary = Dados.catalogo.item(it.ref)
	var txt: String = "E   %s" % reg.name
	if it.qtd > 1:
		txt += " ×%d" % it.qtd
	if reg.has("rarity"):
		txt += "   (%s)" % Forja.raridade(reg.rarity).name.to_lower()
	if reg.id.begins_with("weapon."):
		txt += "   dano %d · %.2f s" % [reg.damage, reg.windup_s + reg.active_s + reg.recovery_s]
		if not c.estado.armas[0].is_empty() and not c.estado.armas[1].is_empty():
			txt += "   (troca por %s)" % c.estado.arma_atual().name
	else:
		txt += "   +%d de %s" % [reg.amount, "vida" if reg.effect == "heal" else "proteção"]
	_dica_txt.text = txt


class Mira extends Control:
	var _t := 0.0
	var _cor := Color.WHITE

	func acertou(guardado: bool) -> void:
		_t = 0.18
		_cor = Color(0.5, 0.8, 1.0) if guardado else Color(1.0, 0.45, 0.3)

	func _process(d: float) -> void:
		if _t > 0.0:
			_t -= d
			queue_redraw()

	func _draw() -> void:
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(d * 6, d * 15, Color(0, 0, 0, 0.55), 4.0)
			draw_line(d * 6, d * 15, Color(1, 1, 1, 0.9), 2.0)
		if _t > 0.0:
			for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				draw_line(d * 9, d * 17, _cor, 3.0)
