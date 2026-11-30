extends SceneTree
## Controllo degli edifici della mappa C in 3D: pavimento a livello (V12–W13 sopra la gola) e primo piano senza pareti proprie (G13).
const DM = preload("res://scripts/motore/dati_mappe.gd")
## Uso: godot --path . --script tests/visivi/mappa_c_edifici.gd -- L H cartella
var ui

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var w := int(args[0]) if args.size() > 0 else 1400
	var h := int(args[1]) if args.size() > 1 else 900
	var dir := args[2] if args.size() > 2 else "/tmp"
	DisplayServer.window_set_size(Vector2i(w, h))
	ui = (load("res://scene/principale.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	_scatti(dir)

func aspetta(k := 20) -> void:
	for i in k:
		await process_frame

func _scatti(dir: String) -> void:
	await aspetta(20)
	ui._scegli_missione()
	await aspetta(10)
	ui._apri_editor_mappe()
	await aspetta(10)
	var ed = ui.get_child(ui.get_child_count() - 1)
	ed.carica("c")
	await aspetta(5)
	ed._esagono("G13")["piani"] = 2
	ed._esagono("G14")["piani"] = 2
	ed._salva()
	ed.bottone_3d.button_pressed = true
	ed._alterna_3d()
	await aspetta(40)
	var v3 = ed.mappa3d_ctrl.vista3d
	for caso in [["G13", 9.0, 20.0]]:
		v3.centra_su(caso[0])
		await aspetta(40)
		v3.distanza = caso[1]
		v3.imbardata = caso[2]
		v3._aggiorna_camera()
		await aspetta(30)
		root.get_viewport().get_texture().get_image().save_png("%s/c_%s_%d.png" % [dir, caso[0], int(caso[2])])
	DM.cancella("mappa_c")
	DM.cancella("mappa_c_3d")
	quit()
