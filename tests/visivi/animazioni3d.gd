extends SceneTree
## Soldati animati della vista 3D: corsa, tiro, passaggi di postura, lancio, colpo, morte, arma in mano.
## Fotografa ogni momento e controlla quale animazione sta girando.
## Uso: xvfb-run godot --path . --script tests/visivi/animazioni3d.gd -- [cartella]
var ui
var errori := []

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args.size() > 0 else "/tmp"
	DisplayServer.window_set_size(Vector2i(900, 640))
	ui = (load("res://scene/principale.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	_vai(dir)

func aspetta(k := 1) -> void:
	for i in k:
		await process_frame

func foto(dir: String, nome: String) -> void:
	await aspetta(2)
	root.get_viewport().get_texture().get_image().save_png("%s/anim_%s.png" % [dir, nome])

func anim(sa) -> String:
	return str(sa.ap.current_animation).trim_prefix("s/")

## Una delle animazioni attese deve essere partita dall’ultimo controllo (anche se è già finita).
func atteso(sa, nomi: Array, momento: String) -> void:
	var nuove: Array = sa.storia.slice(int(sa.get_meta("letto", 0)))
	sa.set_meta("letto", sa.storia.size())
	if not (nomi.any(func(n): return n in nuove) or anim(sa) in nomi):
		errori.append("%s: partite %s, adesso %s, attese %s" % [momento, str(nuove), anim(sa), str(nomi)])

func _vai(dir: String) -> void:
	await aspetta(20)
	ui._pref_grafica["3d"] = true
	ui._avvia_missione(1, false, false)
	await aspetta(5)
	var p = ui.p
	for a in p.americani():
		p.schiera([a.id], "A1")
	p.inizia_missione()
	for a in p.americani():
		a.hex = ""
	var a = p.u("A")
	a.hex = "G6"
	a.postura = "standing"
	var b = p.u("C")
	b.hex = "G6"
	b.postura = "crouching"
	ui.selezione = []
	ui._aggiorna_tutto(true)
	var m2 = ui.mappa
	var v3 = m2.vista3d
	v3.bersaglio = v3.centro3d("G6")
	v3.imbardata = 1.4
	v3.beccheggio = 18.0
	v3.distanza = 1.9
	await aspetta(20)
	var fig: Node3D = v3._figure["A"]
	var sa = fig.get_node_or_null("animato")
	if sa == null:
		errori.append("nessun soldato animato per A")
		_fine()
		return
	if fig.get_node("corpo").visible:
		errori.append("la vecchia miniatura è ancora visibile")
	atteso(sa, ["fermo"], "in piedi, fermo")
	if sa._arma_mi == null or sa.nome_arma != "bar":
		errori.append("A dovrebbe avere il BAR in mano, ha «%s»" % sa.nome_arma)
	else:
		var mano: Vector3 = sa._mano(sa._md).origin
		if sa._arma_mi.global_position.distance_to(mano) > 0.25:
			errori.append("l’arma non è in mano")
	await foto(dir, "fermo")
	# corsa da F6 a G6
	m2.direzioni["A"] = ["F6", "G6"]
	m2.mobili["A"] = {"da": "F6", "a": "G6", "t0": m2._t, "dur": 1.2, "off": 0.0}
	await _attendi(0.4)
	atteso(sa, ["corre"], "in movimento")
	await foto(dir, "corsa")
	await _attendi(0.9)
	m2.mobili.erase("A")
	await _attendi(0.4)
	atteso(sa, ["fermo"], "fermo dopo la corsa")
	# tiro in piedi
	m2.direzioni["A"] = ["G6", "H6"]
	m2.spari["A"] = m2._t
	await _attendi(0.15)
	atteso(sa, ["spara"], "tiro in piedi")
	await foto(dir, "tiro")
	await _attendi(1.2)
	# in piedi → accovacciato → prono
	a.postura = "crouching"
	await _attendi(0.3)
	atteso(sa, ["piedi_acc"], "passaggio in piedi-accovacciato")
	await foto(dir, "accovacciarsi")
	await _attendi(1.5)
	atteso(sa, ["acc"], "accovacciato fermo")
	# lancio da accovacciato
	m2.lanci["A"] = m2._t
	m2.spari["A"] = m2._t
	await _attendi(0.6)
	atteso(sa, ["granata"], "lancio")
	await foto(dir, "granata")
	await _attendi(3.0)
	a.postura = "prone"
	await _attendi(0.4)
	atteso(sa, ["acc_prono"], "passaggio accovacciato-prono")
	await _attendi(1.6)
	atteso(sa, ["prono"], "prono fermo")
	m2.spari["A"] = m2._t
	await _attendi(0.2)
	atteso(sa, ["prono_spara"], "tiro da prono")
	await foto(dir, "prono_tiro")
	await _attendi(1.0)
	# C accovacciato colpito alle spalle e ucciso
	var sc = v3._figure["C"].get_node("animato")
	m2.colpi["C"] = {"t": m2._t, "da": "G9", "tipo": "ucciso"}
	b.stato = "morto"
	await _attendi(0.3)
	atteso(sc, ["morte_acc"], "morte da accovacciato")
	await _attendi(2.2)
	await foto(dir, "morte")
	# A incapacitato
	a.stato = "incapacitato"
	await _attendi(0.3)
	atteso(sa, ["morte_testa", "agonia"], "incapacitato da prono")
	await _attendi(1.0)
	await foto(dir, "a_terra")
	_fine()

func _fine() -> void:
	print("ERRORI: ", errori if not errori.is_empty() else "nessuno")
	quit(1 if not errori.is_empty() else 0)

func _attendi(sec: float) -> void:
	var t0: float = ui.mappa._t
	while ui.mappa._t - t0 < sec:
		await process_frame
