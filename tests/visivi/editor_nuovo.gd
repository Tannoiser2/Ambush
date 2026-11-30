extends SceneTree
## Editor: linea di vista di prova, parete curva, primo piano, edifici 3D a livello.
## Uso: godot --path . --script tests/visivi/editor_nuovo.gd -- L H cartella mappa esagono3d
const DM = preload("res://scripts/motore/dati_mappe.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var w := int(args[0]) if args.size() > 0 else 1366
	var h := int(args[1]) if args.size() > 1 else 1024
	var dir := args[2] if args.size() > 2 else "/tmp"
	var lettera := args[3] if args.size() > 3 else "c"
	var hex3d := args[4] if args.size() > 4 else "G13"
	DisplayServer.window_set_size(Vector2i(w, h))
	var ed = load("res://scripts/ui/editor_mappe.gd").new()
	root.add_child(ed)
	ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 15: await process_frame
	ed.carica(lettera)
	for i in 5: await process_frame
	ed._imposta_modo("los")
	ed.los_a = "B3"
	ed.los_b = "M9"
	ed._calcola_los()
	ed._rid()
	for i in 6: await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/ed_los_%s_%dx%d.png" % [dir, lettera, w, h])
	ed._imposta_modo("edifici")
	ed.piano_ed = 1
	ed._tavolozza()
	ed._rid()
	for i in 6: await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/ed_piano1_%s_%dx%d.png" % [dir, lettera, w, h])
	ed.piano_ed = 0
	ed.bottone_3d.button_pressed = true
	ed._alterna_3d()
	for i in 40: await process_frame
	var v3 = ed.mappa3d_ctrl.vista3d
	v3.centra_su(hex3d)
	for i in 40: await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/ed_3d_%s_%dx%d.png" % [dir, lettera, w, h])
	quit()
