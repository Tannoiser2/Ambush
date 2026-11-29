extends SceneTree
## Controllo della mappa B: allineamento dell'immagine col reticolo e campanile di S13 (piano terra e primo piano).
## Uso: godot --path . --script tests/visivi/mappa_b_controllo.gd -- L H cartella
const MappaScript = preload("res://scripts/ui/mappa.gd")
var ui

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var w := int(args[0]) if args.size() > 0 else 1600
	var h := int(args[1]) if args.size() > 1 else 1000
	var dir := args[2] if args.size() > 2 else "/tmp"
	DisplayServer.window_set_size(Vector2i(w, h))
	ui = (load("res://scene/principale.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	_scatti(dir, "%dx%d" % [w, h])

func aspetta(k := 20) -> void:
	for i in k:
		await process_frame

func scatto(dir: String, nome: String) -> void:
	await aspetta(8)
	root.get_viewport().get_texture().get_image().save_png("%s/b_%s.png" % [dir, nome])

func _inquadra(ed, p: Vector2, z: float) -> void:
	ed.zoom = z
	ed.spostamento = ed.tela.size / 2.0 - p * z
	ed._limita()

func _scatti(dir: String, tag: String) -> void:
	await aspetta(20)
	ui._scegli_missione()
	await aspetta(10)
	ui._apri_editor_mappe()
	await aspetta(10)
	var ed = ui.get_child(ui.get_child_count() - 1)
	ed.carica("b")
	await aspetta(5)
	ed._imposta_modo("terreno")
	for h in ["A5", "M10", "Y15"]:
		_inquadra(ed, MappaScript.centro_tex(h), 0.5)
		await scatto(dir, tag + "_" + h)
	ed._imposta_modo("edifici")
	ed.piano_ed = 1
	_inquadra(ed, MappaScript.centro_tex("S13"), 0.9)
	await scatto(dir, tag + "_S13_editor_piano1")
	ed.piano_ed = 0
	await scatto(dir, tag + "_S13_editor_terra")
	ed.bottone_3d.button_pressed = true
	ed._alterna_3d()
	await aspetta(40)
	var v3 = ed.mappa3d_ctrl.vista3d
	v3.centra_su("S13")
	await aspetta(60)
	await get_root().get_tree().create_timer(0.6).timeout
	v3.distanza = 3.0
	v3._aggiorna_camera()
	await scatto(dir, tag + "_S13_3d")
	v3.imbardata += 90.0
	v3._aggiorna_camera()
	await scatto(dir, tag + "_S13_3d_b")
	v3.imbardata += 90.0
	v3._aggiorna_camera()
	await scatto(dir, tag + "_S13_3d_c")
	quit()
