extends SceneTree
## Scena con molti soldati animati (americani e tedeschi, tre posture, morti) a distanza normale di gioco.
## Uso: xvfb-run godot --path . --script tests/visivi/soldati3d_scena.gd -- [larghezza] [altezza] [cartella]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var w := int(a[0]) if a.size() > 0 else 1024
	var h := int(a[1]) if a.size() > 1 else 768
	var dir := a[2] if a.size() > 2 else "/tmp"
	DisplayServer.window_set_size(Vector2i(w, h))
	var ui = (load("res://scene/principale.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	for i in 20: await process_frame
	ui._pref_grafica["3d"] = true
	ui._avvia_missione(1, false, false)
	for i in 5: await process_frame
	ui._chiudi_finestra()
	var p = ui.p
	for x in p.americani():
		p.schiera([x.id], "A1")
	p.inizia_missione()
	var posti := {"A": ["F6", "standing"], "B": ["F6", "crouching"], "C": ["G6", "crouching"], "D": ["G6", "prone"], "E": ["F7", "standing"], "F": ["G7", "prone"], "G": ["F7", "crouching"], "H": ["G7", "standing"]}
	for id in posti:
		var x = p.u(id)
		x.hex = posti[id][0]
		x.postura = posti[id][1]
	p.u("H").stato = "morto"
	# due tedeschi davanti
	var n := 0
	for id in p.s.unita:
		var y = p.s.unita[id]
		if str(y.lato) == "de" and n < 3:
			y.hex = ["H8", "H8", "I7"][n]
			y.stato = "attivo"
			y.attivo = true
			y.postura = ["standing", "prone", "crouching"][n]
			n += 1
	ui.selezione = ["A"]
	ui._aggiorna_tutto(true)
	var v3 = ui.mappa.vista3d
	v3.bersaglio = v3.centro3d("G7")
	v3.imbardata = 0.5
	v3.beccheggio = 34.0
	v3.distanza = 5.5
	var t0 := Time.get_ticks_msec()
	for i in 60: await process_frame
	print("60 fotogrammi in %d ms" % (Time.get_ticks_msec() - t0))
	var figure := 0
	for id in v3._figure:
		if v3._figure[id].get_node_or_null("animato") != null:
			figure += 1
	print("FIGURE ANIMATE: ", figure)
	root.get_viewport().get_texture().get_image().save_png("%s/soldati3d_%dx%d.png" % [dir, w, h])
	quit()
