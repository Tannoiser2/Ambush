extends SceneTree
## Scatti dell'interfaccia delle azioni: turno di un tedesco (CHI AGISCE · PERCHÉ · COSA SUCCEDE) e turno di un
## americano (CHI AGISCE · AZIONI). Gioca come partita_ui finché compare un turno tedesco.
## Uso: xvfb-run godot --path . --script tests/visivi/scheda_azioni.gd -- [larghezza] [altezza] [cartella] [seme]
const E = preload("res://scripts/motore/esagoni.gd")
var ui
var dir := "/tmp"
var tag := ""
var presi := {}

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var w := int(args[0]) if args.size() > 0 else 1366
	var h := int(args[1]) if args.size() > 1 else 1024
	dir = args[2] if args.size() > 2 else "/tmp"
	var seme := int(args[3]) if args.size() > 3 else 3
	tag = "%dx%d" % [w, h]
	DisplayServer.window_set_size(Vector2i(w, h))
	ui = (load("res://scene/principale.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	_gioca(seme)

func aspetta(n := 6) -> void:
	for i in n:
		await process_frame

func scatto(nome: String) -> void:
	if presi.has(nome):
		return
	presi[nome] = true
	await aspetta(8)
	root.get_viewport().get_texture().get_image().save_png("%s/azioni_%s_%s.png" % [dir, tag, nome])
	print("scatto ", nome)

func _verso(a: Dictionary, meta: String, rng: RandomNumberGenerator) -> String:
	var migliore := ""
	var dmin := 999.0
	for d in ui.p.destinazioni(a.id):
		var dd: float = E.distanza(d, meta) + rng.randf() * 1.5
		if dd < dmin:
			dmin = dd
			migliore = d
	return migliore

## Segue la riproduzione passo passo: scatta al primo turno tedesco e alla prima consapevolezza.
func riproduci() -> void:
	var giri := 0
	var fermo := 0
	while fermo < 4 and giri < 1500:
		giri += 1
		await process_frame
		if ui._in_attesa:
			fermo = 0
			var t := str(ui._tipo_passo)
			if t == "tedesco" and ui.sch_esito.text.length() > 30:
				await scatto("tedesco")
			elif t == "consapevolezza":
				await scatto("consapevolezza")
			elif t == "iniziativa":
				await scatto("iniziativa")
			ui._avanti = true
		elif ui.riproducendo:
			fermo = 0
		else:
			fermo += 1

func _gioca(seme: int) -> void:
	await create_timer(0.4).timeout
	var rng := RandomNumberGenerator.new()
	rng.seed = seme * 7919
	var p = ui.p
	ui._chiudi_pagina_missioni()
	p.nuova(seme)
	ui._chiudi_finestra()
	ui.automatico = false
	ui.mappa.velocita = 60.0
	ui._aggiorna_tutto(true)
	ui.selezione = ["A"]
	ui._aggiorna_tutto()
	await scatto("americano_operazioni")
	var mete := ["T8", "K13", "T12"]
	var comandi := 0
	while p.s.fase != "fine" and comandi < 300 and presi.size() < 6:
		comandi += 1
		if p.s.fase == "operazioni":
			var attivi: Array = p.americani().filter(func(x): return (x.stato == "attivo" and x.hex != "") or x.stato == "fuori")
			if attivi.is_empty():
				break
			var a: Dictionary = attivi[rng.randi_range(0, attivi.size() - 1)]
			ui.selezione = [a.id]
			ui._aggiorna_tutto()
			if a.hex != "" and a.postura != "standing":
				ui._esito(p.cambia_postura(a.id, "standing"))
			else:
				var meta: String = mete[maxi(0, "ABCDEFGH".find(a.lettera)) % 3]
				var v := _verso(a, meta, rng)
				if v != "" and a.hex != meta:
					ui._clic_mappa(v, 1)
		else:
			var di_turno: Array = p.americani_di_turno()
			if di_turno.is_empty():
				ui._prosegui()
			else:
				var a: Dictionary = di_turno[0]
				ui.selezione = [a.id]
				ui._aggiorna_tutto()
				if not ui.riproducendo:
					await scatto("americano_turno")
				var fatto := false
				if a.postura == "prone" and p.s.turno.is_empty() and not a.ferito:
					ui._esito(p.cambia_postura(a.id, "crouching"))
				for g in p.tedeschi_attivi():
					if fatto or p.puo_agire(a) != "":
						continue
					for arma in p.armi_da_fuoco(a):
						if p.probabilita_tiro(a, arma, g, true).ok:
							ui.arma_scelta[a.id] = arma.tipo
							ui.modo = "mirato"
							ui._aggiorna_tutto()
							await scatto("americano_mira")
							ui._spara(a, g)
							fatto = true
							break
				if not fatto and p.puo_agire(a) == "":
					ui._esito(p.passa(a.id))
		await riproduci()
	print("fine scatti: ", presi.keys())
	quit()
