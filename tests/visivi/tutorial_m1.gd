extends SceneTree
## Gioca la missione 1 con il tutorial attivo, attraverso l’interfaccia (così le lezioni scattano
## durante la riproduzione come per il giocatore). Fotografa la prima pagina di ogni lezione e
## controlla che ogni pagina di ogni capitolo stia sullo schermo senza scorrere.
## Uso: xvfb-run godot --path . --script tests/visivi/tutorial_m1.gd -- [larghezza] [altezza] [cartella] [seme] [foto: 0/1]
var ui
var rng := RandomNumberGenerator.new()
var errori: Array = []
var viste_ordine: Array = []
var dir := "/tmp"
var tag := ""
var foto := true

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var w := int(args[0]) if args.size() > 0 else 1024
	var h := int(args[1]) if args.size() > 1 else 768
	dir = args[2] if args.size() > 2 else "/tmp"
	var seme := int(args[3]) if args.size() > 3 else 1
	foto = (args[4] != "0") if args.size() > 4 else true
	tag = "%dx%d" % [w, h]
	DisplayServer.window_set_size(Vector2i(w, h))
	rng.seed = seme
	ui = (load("res://scene/principale.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	_vai(seme)

func aspetta(k := 3) -> void:
	for i in k:
		await process_frame

func scatta(nome: String) -> void:
	if foto:
		root.get_viewport().get_texture().get_image().save_png("%s/tut_%s_%s.png" % [dir, nome, tag])

func bottoni(nodo: Node, out: Array) -> void:
	for c in nodo.get_children():
		if c is Button and c.visible and not c.disabled:
			out.append(c)
		bottoni(c, out)

## Controlla che il riquadro stia tutto nello schermo e nell’area della mappa (in altezza).
func controlla_pannello(nome: String) -> void:
	var t = ui.tutorial
	var r: Rect2 = t._pannello.get_global_rect()
	var schermo: Rect2 = ui.get_global_rect()
	if not schermo.encloses(r.grow(-1)):
		errori.append("%s: il riquadro esce dallo schermo %s" % [nome, str(r)])
	if r.size.y > ui.mappa.get_global_rect().size.y + 2 and t._dim <= 12:
		errori.append("%s: la pagina non sta nell’area della mappa (%d px)" % [nome, int(r.size.y)])

## Ogni capitolo, ogni pagina: deve stare nello schermo.
func tutte_le_pagine() -> void:
	var Testi = load("res://scripts/ui/tutorial_testi.gd")
	for c in Testi.CAPITOLI:
		for i in (c.pagine as Array).size():
			ui.tutorial.leggi(c.id, i)
			await aspetta(8)
			controlla_pannello("%s/%d" % [c.id, i + 1])
			if "%s/%d" % [c.id, i + 1] in ["operazioni/3", "tiro/3", "iniziativa/2", "benvenuto/5", "veicoli/2", "comandi/1"]:
				scatta("pagina_%s_%d" % [c.id, i + 1])
	ui.tutorial._chiudi(true)

func _vai(seme: int) -> void:
	await aspetta(20)
	# menù: la missione 1 ha il bottone Tutorial
	ui._mostra_missione_scelta(1)
	await aspetta(10)
	var lista: Array = []
	bottoni(ui._bottoni_missione, lista)
	if lista.filter(func(b): return b.text == "Tutorial").is_empty():
		errori.append("manca il bottone Tutorial nella missione 1")
	scatta("menu")
	ui._avvia_tutorial()
	ui.p.nuova(seme, true)
	ui.p.s["tutorial"] = {"viste": [], "auto": true}
	ui.selezione = ["A"]
	ui._aggiorna_tutto(true)
	await aspetta(10)
	var passi := 0
	var ultima := ""
	var p = ui.p
	while p.s.fase != "fine" and passi < 900:
		passi += 1
		await process_frame
		if ui.tutorial.aperto():
			var id := str(ui.tutorial._capitolo.get("id", ""))
			var chiave := "%s/%d" % [id, ui.tutorial._pagina]
			if chiave != ultima:
				ultima = chiave
				await aspetta(6)
				controlla_pannello(chiave)
				if ui.tutorial._pagina == 0 and not id in viste_ordine:
					viste_ordine.append(id)
					scatta("%02d_%s" % [viste_ordine.size(), id])
			ui.tutorial._vai(1)
			continue
		if ui.finestra.visible:
			ui._chiudi_finestra()
			continue
		if ui.riproducendo:
			ui._premi_continua()
			continue
		await aspetta(2)
		if ui.tutorial.aperto():
			continue
		match str(p.s.fase):
			"schieramento":
				var ing: Array = p.esagoni_ingresso()
				var gruppi := [["A", "D", "E"], ["B", "C"], ["F", "G", "H"]]
				for i in gruppi.size():
					p.schiera(gruppi[i], ing[2 + i * 3])
				ui._esito(p.inizia_missione())
			"operazioni":
				_mossa_operazioni(p)
			_:
				await _mossa_round(p)
	# se la partita non è finita da sola, la squadra si ritira: si vedono le lezioni di fine missione
	if p.s.fase != "fine":
		while ui.riproducendo or ui.tutorial.aperto():
			if ui.tutorial.aperto():
				ui.tutorial._vai(1)
			else:
				ui._premi_continua()
			await process_frame
		ui._esito(p.termina_missione("ritirata"))
		var k := 0
		while (ui.riproducendo or ui.tutorial.aperto()) and k < 600:
			k += 1
			await process_frame
			if ui.tutorial.aperto():
				var id := str(ui.tutorial._capitolo.get("id", ""))
				if ui.tutorial._pagina == 0 and not id in viste_ordine:
					await aspetta(6)
					viste_ordine.append(id)
					scatta("%02d_%s" % [viste_ordine.size(), id])
				ui.tutorial._vai(1)
			elif ui.riproducendo:
				ui._premi_continua()
	var Testi = load("res://scripts/ui/tutorial_testi.gd")
	var auto_tot: Array = Testi.CAPITOLI.filter(func(c): return c.get("auto", false)).map(func(c): return c.id)
	print("LEZIONI APERTE (%d di %d automatiche): %s" % [viste_ordine.size(), auto_tot.size(), ", ".join(viste_ordine)])
	print("NON INCONTRATE: ", ", ".join(auto_tot.filter(func(x): return not x in viste_ordine)))
	print("FINE: fase %s dopo %d passi" % [p.s.fase, passi])
	# indice del manuale e controllo di tutte le pagine
	ui.tutorial.mostra_indice()
	await aspetta(10)
	scatta("indice")
	ui._chiudi_finestra()
	await tutte_le_pagine()
	print("ERRORI: ", errori if not errori.is_empty() else "nessuno")
	quit(1 if not errori.is_empty() else 0)

func _mossa_operazioni(p) -> void:
	var cand: Array = p.americani().filter(func(x): return x.stato == "attivo" and x.hex != "" and not p.destinazioni(x.id).is_empty())
	if cand.is_empty():
		p.termina_missione("ritirata")
		ui._aggiorna_tutto()
		return
	var a: Dictionary = cand[rng.randi_range(0, cand.size() - 1)]
	ui.selezione = [a.id]
	var dest: Array = p.destinazioni(a.id)
	# verso sud-est, dove sono gli obiettivi
	dest.sort_custom(func(x, y): return (x.unicode_at(0) + int(x.substr(1))) > (y.unicode_at(0) + int(y.substr(1))))
	var h: String = dest[0] if rng.randf() < 0.7 else dest[rng.randi_range(0, dest.size() - 1)]
	ui._esito(p.muovi([a.id], h))

func _mossa_round(p) -> void:
	var di_turno: Array = p.americani_di_turno()
	if p.s.pausa != "" or di_turno.is_empty():
		ui._prosegui()
		return
	var a: Dictionary = di_turno[0]
	ui.selezione = [a.id]
	ui._aggiorna_tutto(false)
	await aspetta(2)
	if ui.tutorial.aperto():
		return
	var tedeschi: Array = p.tedeschi_attivi()
	var armi: Array = p.armi_da_fuoco(a)
	if not tedeschi.is_empty() and not armi.is_empty() and rng.randf() < 0.7:
		ui._imposta_modo(a, "mirato")
		await aspetta(2)
		if ui.tutorial.aperto():
			return
		for g in tedeschi:
			var r: Dictionary = p.tiro(a.id, str(armi[0].tipo), g.id, true)
			if r.get("ok", false):
				ui._esito(r)
				return
		ui.modo = ""
	var dest: Array = p.destinazioni(a.id) if str(p.s.turno.get("azione", "")) in ["", "muovi"] else []
	if not dest.is_empty() and rng.randf() < 0.5:
		ui._esito(p.muovi([a.id], dest[rng.randi_range(0, dest.size() - 1)]))
		return
	var lista: Array = []
	bottoni(ui.flusso_azioni, lista)
	var fine: Array = lista.filter(func(b): return str(b.text).begins_with("Passa") or str(b.text).begins_with("Fine") or str(b.text).begins_with("Prosegui") or str(b.text).begins_with("Termina"))
	if not fine.is_empty():
		fine[0].emit_signal("pressed")
	elif not lista.is_empty():
		lista[0].emit_signal("pressed")
