extends SceneTree
## Renderiza ícones transparentes dos modelos de armas e itens em assets/electus/icones/.
## Uso (precisa de tela): tools/godot.sh --path . -s res://tools/gerar_icones.gd


func _initialize() -> void:
	await process_frame
	var vp := SubViewport.new()
	vp.size = Vector2i(192, 192)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-40, -30, 0)
	luz.light_energy = 1.6
	vp.add_child(luz)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.sky = Sky.new()
	we.environment.sky.sky_material = ProceduralSkyMaterial.new()
	we.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.8, 1.0)
	we.environment.ambient_light_energy = 0.8
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, 0, 10)
	vp.add_child(cam)
	cam.current = true
	var alvos := {}
	for k in Aparencia.ARMAS:
		if Aparencia.ARMAS[k].cena != "":
			alvos[k] = Aparencia.ARMAS[k].cena
	alvos.merge(Aparencia.ITENS)
	for nome in alvos:
		var piv := Node3D.new()
		vp.add_child(piv)
		var pronta := ForjaVisual.pronta(nome)
		var n: Node3D = ForjaVisual.no(pronta) if not pronta.is_empty() else load(alvos[nome]).instantiate()
		piv.add_child(n)
		var arma: bool = Aparencia.ARMAS.has(nome)
		var deitada: bool = arma and Aparencia.ARMAS[nome].ponta <= 0.0
		piv.rotation_degrees = Vector3(55, -45, 0) if deitada else (Vector3(8, 25, -45) if arma and nome != "escudo" else Vector3(10, 25, 0))
		await process_frame
		var bb := AABB()
		var pri := true
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = m.global_transform * m.get_aabb()
			bb = b if pri else bb.merge(b)
			pri = false
		cam.position = Vector3(bb.get_center().x, bb.get_center().y, 10)
		cam.size = maxf(bb.size.x, bb.size.y) * 1.1
		for i in 3:
			await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://assets/electus/icones/%s.png" % nome)
		print(nome)
		piv.free()
	quit()
