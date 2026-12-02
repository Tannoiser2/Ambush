extends Control
## Tutorial della missione 1 e manuale completo delle regole.
## Un riquadro di carta che si posa sopra la mappa (trascinabile, riducibile a una linguetta),
## con una cornice che pulsa attorno alla parte dello schermo di cui parla la pagina.
## Le lezioni automatiche si aprono una volta sola: quelle già lette stanno nello stato della partita.

const Testi = preload("res://scripts/ui/tutorial_testi.gd")

## Dopo certi capitoli se ne apre subito un altro, perché parlano dello stesso momento.
const SEGUE := {"benvenuto": "operazioni", "consapevolezza": "linea_vista", "attivazione": "round"}

signal chiuso

## Callable(nome: String) -> Rect2 globale della zona da evidenziare («» se non c’è).
var zona: Callable
## Callable() -> Rect2 globale in cui il riquadro può posarsi (l’area della mappa).
var area: Callable
## Callable(contenuto: Control, larghezza: float): apre una finestra al centro (per l’indice).
var apri_finestra: Callable
var chiudi_finestra: Callable
## Callable() -> Dictionary: lo stato del tutorial nella partita ({"viste": [], "auto": bool}), o {} se non attivo.
var stato: Callable

var _pannello: PanelContainer
var _linguetta: Button
var _cornice: Panel
var _capitolo: Dictionary = {}
var _pagina := 0
var _bloccante := false
var _dim := 16
var _trascina := false
var _spostato := false
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cornice = Panel.new()
	_cornice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sc := StyleBoxFlat.new()
	sc.bg_color = Color(1.0, 0.82, 0.3, 0.08)
	sc.border_color = Color("ffcf4d")
	sc.set_border_width_all(7)
	sc.set_corner_radius_all(6)
	sc.shadow_color = Color(1.0, 0.8, 0.3, 0.45)
	sc.shadow_size = 12
	_cornice.add_theme_stylebox_override("panel", sc)
	_cornice.visible = false
	add_child(_cornice)
	_pannello = PanelContainer.new()
	var st := Tema.carta(14)
	st.border_color = Tema.OTTONE
	st.set_border_width_all(2)
	_pannello.add_theme_stylebox_override("panel", st)
	_pannello.visible = false
	_pannello.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_pannello)
	_linguetta = Tema.bottone("TUTORIAL", func(): riapri())
	_linguetta.tooltip_text = "Riapri il tutorial"
	_linguetta.add_theme_color_override("font_color", Tema.OTTONE)
	_linguetta.custom_minimum_size = Vector2(120, 36)
	_linguetta.visible = false
	add_child(_linguetta)

func attivo() -> bool:
	return stato.is_valid() and not (stato.call() as Dictionary).is_empty()

func aperto() -> bool:
	return _pannello.visible

func bloccante() -> bool:
	return _pannello.visible and _bloccante

## Apre la lezione automatica `id` se il tutorial è attivo e non è già stata letta.
## Restituisce true se l’ha aperta: chi la chiama può aspettare il segnale `chiuso`.
func lezione(id: String) -> bool:
	if not attivo():
		return false
	var st: Dictionary = stato.call()
	if not bool(st.get("auto", true)):
		return false
	var viste: Array = st.get("viste", [])
	if id in viste:
		return false
	var c := Testi.capitolo(id)
	if c.is_empty():
		return false
	viste.append(id)
	st["viste"] = viste
	_apri(c, 0, true)
	return true

## Apre un capitolo dal manuale: non blocca la partita e non conta come lezione letta.
func leggi(id: String, pagina := 0) -> void:
	var c := Testi.capitolo(id)
	if c.is_empty():
		return
	_apri(c, pagina, false)

func riapri() -> void:
	_linguetta.visible = false
	if _capitolo.is_empty():
		mostra_indice()
	else:
		_apri(_capitolo, _pagina, false)

func _apri(c: Dictionary, pagina: int, blocca: bool) -> void:
	_capitolo = c
	_pagina = clampi(pagina, 0, (c.pagine as Array).size() - 1)
	_bloccante = blocca or _bloccante
	_dim = 16
	_linguetta.visible = false
	_pannello.visible = true
	move_to_front()
	_render()

## Tastiera: Spazio e Invio vanno avanti, Esc riduce il riquadro.
func tasto(esc: bool) -> void:
	if esc:
		_chiudi(true)
	else:
		_vai(1)

func _chiudi(riduci: bool) -> void:
	_pannello.visible = false
	_cornice.visible = false
	var era_bloccante := _bloccante
	# una lezione ne porta con sé un’altra dello stesso momento
	if era_bloccante and not riduci and SEGUE.has(str(_capitolo.get("id", ""))):
		var prossima: String = SEGUE[_capitolo.id]
		_bloccante = false
		if lezione(prossima):
			_bloccante = true
			return
	_bloccante = false
	_linguetta.visible = attivo()
	_posa_linguetta()
	if era_bloccante:
		chiuso.emit()

# ------------------------------------------------------------------ riquadro
func _render() -> void:
	for c in _pannello.get_children():
		_pannello.remove_child(c)
		c.queue_free()
	var pagine: Array = _capitolo.pagine
	var pg: Dictionary = pagine[_pagina]
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_pannello.add_child(vb)
	# testata: si trascina da qui
	var testa := HBoxContainer.new()
	testa.mouse_filter = Control.MOUSE_FILTER_STOP
	testa.mouse_default_cursor_shape = Control.CURSOR_MOVE
	testa.gui_input.connect(_input_testata)
	var n := Testi.indice_di(str(_capitolo.id)) + 1
	var sopra := Tema.etichetta("TUTORIAL · %s · CAPITOLO %d DI %d" % [str(Testi.PARTI[int(_capitolo.parte)]).to_upper(), n, Testi.CAPITOLI.size()], Tema.testo_bold, 12, Tema.ROSSO)
	sopra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sopra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sopra.clip_text = true
	testa.add_child(sopra)
	var riduci := Tema.bottone("Riduci", func(): _chiudi(true), "Nasconde il tutorial: si riapre dalla linguetta TUTORIAL")
	riduci.custom_minimum_size = Vector2(70, 28)
	testa.add_child(riduci)
	vb.add_child(testa)
	var tit := Tema.titolo(str(_capitolo.titolo).to_upper(), 22, Tema.INCHIOSTRO)
	tit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tit.custom_minimum_size = Vector2(200, 0)
	vb.add_child(tit)
	if pagine.size() > 1 or str(pg.t) != str(_capitolo.titolo):
		var sot := Tema.etichetta(str(pg.t), Tema.testo_bold, _dim + 1, Tema.INCHIOSTRO_TENUE)
		sot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sot.custom_minimum_size = Vector2(200, 0)
		vb.add_child(sot)
	var linea := ColorRect.new()
	linea.color = Tema.INCHIOSTRO_TENUE
	linea.custom_minimum_size = Vector2(0, 2)
	vb.add_child(linea)
	var corpo := RichTextLabel.new()
	corpo.bbcode_enabled = true
	corpo.fit_content = true
	corpo.scroll_active = false
	corpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.custom_minimum_size = Vector2(200, 0)
	corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_theme_font_override("normal_font", Tema.testo)
	corpo.add_theme_font_override("bold_font", Tema.testo_bold)
	corpo.add_theme_font_size_override("normal_font_size", _dim)
	corpo.add_theme_font_size_override("bold_font_size", _dim)
	corpo.add_theme_font_size_override("table_font_size", _dim)
	corpo.add_theme_color_override("default_color", Tema.INCHIOSTRO)
	corpo.add_theme_constant_override("line_separation", 1)
	corpo.text = str(pg.x)
	vb.add_child(corpo)
	# piede
	var piede := HBoxContainer.new()
	piede.add_theme_constant_override("separation", 6)
	var ind := Tema.bottone("Indietro", func(): _vai(-1))
	ind.disabled = _pagina == 0
	ind.custom_minimum_size = Vector2(86, 36)
	piede.add_child(ind)
	var num := Tema.etichetta("%d / %d" % [_pagina + 1, pagine.size()], Tema.testo_bold, 14, Tema.INCHIOSTRO_TENUE)
	num.custom_minimum_size = Vector2(44, 0)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	piede.add_child(num)
	var vuoto := Control.new()
	vuoto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	piede.add_child(vuoto)
	var indice := Tema.bottone("Indice", mostra_indice, "Tutti i capitoli del manuale")
	indice.custom_minimum_size = Vector2(76, 36)
	piede.add_child(indice)
	var ultima := _pagina == pagine.size() - 1
	var av := Tema.bottone("Avanti" if not ultima else ("Ho capito" if _bloccante else "Chiudi"), func(): _vai(1))
	av.custom_minimum_size = Vector2(104, 36)
	av.add_theme_color_override("font_color", Tema.OTTONE)
	piede.add_child(av)
	vb.add_child(piede)
	_posa.call_deferred(str(pg.get("ev", "")))

func _vai(d: int) -> void:
	var pagine: Array = _capitolo.pagine
	if _pagina + d >= pagine.size():
		_chiudi(false)
		return
	_pagina = clampi(_pagina + d, 0, pagine.size() - 1)
	_dim = 16
	_render()

## Sistema larghezza, carattere e posizione: tutto deve stare nell’area senza scorrere.
func _posa(ev: String) -> void:
	if not _pannello.visible:
		return
	var a: Rect2 = area.call() if area.is_valid() else get_global_rect()
	if a.size.x < 50:
		a = get_global_rect()
	var w := clampf(a.size.x * 0.58, 380.0, 580.0)
	w = minf(w, get_global_rect().size.x - 20)
	_pannello.custom_minimum_size = Vector2(w, 0)
	_pannello.size = Vector2(w, 0)
	await get_tree().process_frame
	if not is_instance_valid(_pannello) or not _pannello.visible:
		return
	_pannello.reset_size()
	var alto_max := maxf(a.size.y - 16, 300.0)
	# carattere più piccolo finché la pagina non sta nell’area
	if _pannello.size.y > alto_max and _dim > 12:
		_dim -= 1
		_render()
		return
	var r_ev := Rect2()
	if ev != "" and zona.is_valid():
		r_ev = zona.call(ev)
	if not _spostato:
		var destra := Vector2(a.end.x - w - 10, a.position.y + 44)
		var sinistra := Vector2(a.position.x + 10, a.position.y + 44)
		var pos := destra
		if r_ev.size.x > 0 and ev != "mappa":
			var r_d := Rect2(destra, _pannello.size)
			var r_s := Rect2(sinistra, _pannello.size)
			if r_d.intersects(r_ev) and not r_s.intersects(r_ev):
				pos = sinistra
		pos.y = minf(pos.y, a.end.y - _pannello.size.y - 6)
		_pannello.global_position = pos
	_tieni_dentro()
	_cornice.set_meta("zona", ev)
	_cornice.visible = r_ev.size.x > 0

func _tieni_dentro() -> void:
	var g := get_global_rect()
	var p := _pannello.global_position
	p.x = clampf(p.x, g.position.x + 4, g.end.x - _pannello.size.x - 4)
	p.y = clampf(p.y, g.position.y + 4, maxf(g.position.y + 4, g.end.y - _pannello.size.y - 4))
	_pannello.global_position = p

func _posa_linguetta() -> void:
	var a: Rect2 = area.call() if area.is_valid() else get_global_rect()
	_linguetta.reset_size()
	_linguetta.global_position = Vector2(a.position.x + 8, a.position.y + 8)

func _input_testata(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_trascina = ev.pressed
		if ev.pressed:
			_spostato = true
	elif ev is InputEventMouseMotion and _trascina:
		_pannello.global_position += ev.relative
		_tieni_dentro()

# ------------------------------------------------------------------ cornice che pulsa
func _process(delta: float) -> void:
	if _cornice.visible:
		_t += delta
		var ev := str(_cornice.get_meta("zona", ""))
		var r: Rect2 = zona.call(ev) if ev != "" and zona.is_valid() else Rect2()
		if r.size.x <= 0:
			_cornice.visible = false
		else:
			r = r.grow(6)
			_cornice.global_position = r.position
			_cornice.size = r.size
			_cornice.modulate.a = 0.6 + 0.4 * sin(_t * 4.0)
	if _linguetta.visible:
		_posa_linguetta()

# ------------------------------------------------------------------ indice del manuale
func mostra_indice() -> void:
	if not apri_finestra.is_valid():
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.add_child(Tema.titolo("MANUALE DI AMBUSH!", 28, Tema.INCHIOSTRO))
	var sot := Tema.etichetta("Tutte le regole, capitolo per capitolo. I capitoli con il segno di spunta li hai già incontrati nel tutorial.", Tema.testo_bold, 14, Tema.ROSSO)
	sot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sot.custom_minimum_size = Vector2(300, 0)
	vb.add_child(sot)
	var linea := ColorRect.new()
	linea.color = Tema.INCHIOSTRO_TENUE
	linea.custom_minimum_size = Vector2(0, 2)
	vb.add_child(linea)
	var viste: Array = (stato.call() as Dictionary).get("viste", []) if attivo() else []
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	vb.add_child(cols)
	var colonne: Array = []
	for i in 4:
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 3)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(c)
		colonne.append(c)
	# quattro colonne: primi passi, Operazioni e dopo lo scontro; Round; combattimento; più avanti
	var colonna_di := [0, 0, 1, 2, 0, 3]
	for parte in [0, 1, 4, 2, 3, 5]:
		var col: VBoxContainer = colonne[colonna_di[parte]]
		var tp := Tema.etichetta(str(Testi.PARTI[parte]).to_upper(), Tema.stencil, 15, Tema.ROSSO)
		col.add_child(tp)
		for i in Testi.CAPITOLI.size():
			var c: Dictionary = Testi.CAPITOLI[i]
			if int(c.parte) != parte:
				continue
			var segno := "[x] " if c.id in viste else ""
			var b := Tema.bottone("%d. %s%s" % [i + 1, segno, str(c.titolo)], func(): chiudi_finestra.call(); leggi(c.id))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(0, 30)
			b.clip_text = true
			col.add_child(b)
	var piede := HBoxContainer.new()
	piede.alignment = BoxContainer.ALIGNMENT_END
	piede.add_theme_constant_override("separation", 8)
	if attivo():
		var st: Dictionary = stato.call()
		var auto: bool = bool(st.get("auto", true))
		var t := Tema.bottone("Lezioni automatiche: %s" % ("sì" if auto else "no"), func():
			st["auto"] = not bool(st.get("auto", true))
			mostra_indice(), "Se le spegni, le lezioni non si aprono più da sole: il manuale resta qui")
		piede.add_child(t)
	piede.add_child(Tema.bottone("Chiudi", func(): chiudi_finestra.call()))
	vb.add_child(piede)
	apri_finestra.call(vb, 980.0)
