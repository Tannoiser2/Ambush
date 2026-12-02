extends Control
## Interfaccia principale: barra delle fasi, scheda della squadra, mappa, scheda dell’azione e comandi,
## pista dei Round, situazione e rapporto.
## Ogni comando del motore viene riprodotto a passi: una fase o un attore alla volta, con la scheda
## dell’azione che dice chi agisce, perché e con quale esito, e i pannelli allineati a ciò che si vede.

const E = preload("res://scripts/motore/esagoni.gd")
const T = preload("res://scripts/motore/tabelle.gd")
const MappaScript = preload("res://scripts/ui/mappa.gd")
const PistaScript = preload("res://scripts/ui/pista.gd")
const FasiScript = preload("res://scripts/ui/fasi.gd")
const TabellaScript = preload("res://scripts/ui/tabella_carta.gd")
const TutorialScript = preload("res://scripts/ui/tutorial.gd")
const ULTIMA := "user://ambush_ultima.json"
const PREFERENZE := "user://ambush_preferenze.json"

const C_CHIARO := "f0e7c9"
const C_TENUE := "a39b78"
const C_ROSSO := "ff8c7a"
const C_VERDE := "b9e08f"
const C_USA := "e6da6a"
const C_DE := "b9cfe0"

var p: Partita
var mappa: Control
var pista: Control
var fasi: Control
var selezione: Array = []
var modo := ""          # "", mirato, rapido, granata, satchel, trascina, cedi, sveglia
var arma_scelta := {}   # id soldato → tipo arma
var _ultimo_click := ""
var _indice_click := 0

# nodi
var lista_squadra: VBoxContainer
var barra_cond: Label
var barra_pv: Label
var caselle_avv: Array = []
var box_comandi: HBoxContainer
var box_chi_us: Control
var chi_us_scheda: VBoxContainer
var chi_us_gruppo: Label
var box_scheda: HBoxContainer
var titolo_azioni: Label
var aiuto_azioni: Label
var flusso_azioni: HFlowContainer
var info_hex: Label
var rapporto: RichTextLabel
var titolo_rapporto: Label
var carte_box: HFlowContainer
var obiettivi_box: HFlowContainer
var velo: ColorRect
var finestra: PanelContainer
var menu_bersagli: PopupMenu
# scheda dell’azione
var sch_pedina: TextureRect
var sch_titolo: Label
var sch_sotto: Label
var sch_perche_titolo: Label
var sch_tabella: Control
var sch_par_box: PanelContainer
var sch_testa: Control
var sch_faccia: TextureRect
var sch_us: VBoxContainer
var sch_par: Label
var sch_perche: RichTextLabel
var sch_esito: RichTextLabel
var sch_continua: Button
var sch_modo: Button
var sch_velocita: Button
var sch_salta: Button
var _perche_righe: Array = []
var _perche_par: Array = []
var _tipo_passo := ""
var _esito_righe: Array = []

# riproduzione
var riproducendo := false
var automatico := false
var _salta_tutto := false
var _salta_passo := false
var _avanti := false
var _in_attesa := false
## Stato mostrato dai pannelli durante la riproduzione (vuoto: stato reale).
var stato_vis: Dictionary = {}
var _chiave_fase := ""
var _lotto := 0
var _mostrate := 0
var _titolo_lotto := ""
var _ultima_sequenza: Array = []
var _ultima_vista: Dictionary = {}
var _ultimo_stato: Dictionary = {}
var _attori_comando: Array = []
var _bersagli_menu: Array = []
var titolo_missione_l: Label
var sottotitolo_l: Label
var _ultimo_esito := ""
var _barra_pc: Control
var tutorial: Control

func _ready() -> void:
	theme = Tema.tema()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	p = Partita.new(_ultima_missione())
	_leggi_preferenze()
	_costruisci()
	mappa.velocita = _velocita_iniziale
	_aggiorna_bottoni_scheda()
	_applica_linee()
	mappa.imposta_grafica(bool(_pref_grafica.mappa), bool(_pref_grafica.pedine))
	_applica_grafica()
	var dati := _leggi_salvataggio()
	if not dati.is_empty() and p.carica(dati):
		_aggiorna_tutto(true)
	else:
		p.nuova(0, true)
		selezione = ["A"]
		_aggiorna_tutto(true)
	# La pagina iniziale è l’elenco illustrato delle missioni.
	_scegli_missione()

# =================================================================== costruzione
func _costruisci() -> void:
	var fondo := ColorRect.new()
	fondo.color = Tema.OLIVA_SCURO
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var radice := VBoxContainer.new()
	radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice.add_theme_constant_override("separation", 0)
	add_child(radice)
	radice.add_child(_barra_superiore())
	fasi = FasiScript.new()
	radice.add_child(fasi)
	var corpo := HBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 8)
	var margine := MarginContainer.new()
	margine.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in ["left", "right", "bottom"]:
		margine.add_theme_constant_override("margin_" + k, 8)
	margine.add_theme_constant_override("margin_top", 6)
	margine.add_child(corpo)
	radice.add_child(margine)
	corpo.add_child(_colonna_squadra())
	corpo.add_child(_colonna_centrale())
	corpo.add_child(_colonna_destra())
	_costruisci_overlay()
	_costruisci_tutorial()

func _barra_superiore() -> Control:
	var pc := PanelContainer.new()
	var st := Tema.scatola(Color("23271b"), Color("3d4430"), 0, 0, 14)
	st.border_width_bottom = 2
	st.border_color = Tema.OTTONE.darkened(0.35)
	pc.add_theme_stylebox_override("panel", st)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	pc.add_child(hb)
	hb.add_child(Tema.titolo("AMBUSH!", 32, Color("efe6c8")))
	var sub := VBoxContainer.new()
	sub.add_theme_constant_override("separation", -4)
	titolo_missione_l = Tema.etichetta(p.titolo_missione().to_upper(), Tema.testo_bold, 16, Tema.OTTONE)
	sottotitolo_l = Tema.etichetta("%s · solitario" % str(p.missione.data), Tema.testo, 13, Tema.KAKI_SPENTO)
	sub.add_child(titolo_missione_l)
	sub.add_child(sottotitolo_l)
	hb.add_child(sub)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	barra_cond = _badge(hb, "CONDIZIONE 1")
	barra_pv = _badge(hb, "PV 0 / 13")
	var avv := VBoxContainer.new()
	avv.add_theme_constant_override("separation", 0)
	avv.add_child(Tema.etichetta("AVVISTAMENTI", Tema.testo_bold, 11, Tema.KAKI_SPENTO))
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 2)
	for i in 10:
		var l := Tema.etichetta(str(i), Tema.testo_bold, 13, Tema.KAKI_SPENTO)
		l.custom_minimum_size = Vector2(18, 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", Tema.scatola(Color("2a2e21"), Color("596146"), 1, 1, 0))
		box.add_child(l)
		riga.add_child(box)
		caselle_avv.append(box)
	avv.add_child(riga)
	hb.add_child(avv)
	hb.add_child(Tema.bottone("Briefing", func(): _mostra_briefing(false, true)))
	hb.add_child(Tema.bottone("Regole", _mostra_regole))
	hb.add_child(Tema.bottone("Grafica", _mostra_grafica, "Mappa originale o realistica, pedine originali o ridisegnate, raggio di comando"))
	hb.add_child(Tema.bottone("Legenda", _mostra_legenda))
	hb.add_child(Tema.bottone("Nuova partita", _chiedi_nuova))
	_barra_pc = pc
	return pc

func _badge(contenitore: Control, testo: String) -> Label:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Tema.scatola(Color("2f3424"), Tema.OTTONE.darkened(0.3), 1, 2, 10))
	var l := Tema.etichetta(testo, Tema.stencil, 18, Tema.KAKI)
	pc.add_child(l)
	contenitore.add_child(pc)
	return l

func _colonna_squadra() -> Control:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(244, 0)
	pc.add_theme_stylebox_override("panel", Tema.carta(6))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	pc.add_child(vb)
	vb.add_child(Tema.titolo("SCHEDA DELLA SQUADRA", 18, Tema.INCHIOSTRO))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lista_squadra = VBoxContainer.new()
	lista_squadra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_squadra.add_theme_constant_override("separation", 3)
	sc.add_child(lista_squadra)
	vb.add_child(sc)
	return pc

func _testo_ricco(dim := 15, colore := Color(C_CHIARO)) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_override("normal_font", Tema.testo)
	l.add_theme_font_override("bold_font", Tema.testo_bold)
	l.add_theme_font_size_override("normal_font_size", dim)
	l.add_theme_font_size_override("bold_font_size", dim)
	l.add_theme_color_override("default_color", colore)
	l.add_theme_constant_override("line_separation", 1)
	return l

func _colonna_centrale() -> Control:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	var cornice := PanelContainer.new()
	cornice.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cornice.add_theme_stylebox_override("panel", Tema.scatola(Color("15170f"), Color("4d5538"), 2, 2, 0))
	mappa = MappaScript.new()
	mappa.partita = p
	mappa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mappa.esagono_cliccato.connect(_clic_mappa)
	mappa.esagono_sopra.connect(_sopra_mappa)
	cornice.add_child(mappa)
	# Controlli sovrapposti alla mappa
	var sovra := Control.new()
	sovra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cornice.add_child(sovra)
	var zoom_box := HBoxContainer.new()
	zoom_box.anchor_left = 1.0
	zoom_box.anchor_right = 1.0
	zoom_box.offset_right = -10
	zoom_box.offset_top = 10
	zoom_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var bm := Tema.bottone("-", func(): mappa.zoom_a(1 / 1.25, mappa.size / 2), "Allontana")
	bm.custom_minimum_size = Vector2(40, 36)
	zoom_box.add_child(bm)
	var bp := Tema.bottone("+", func(): mappa.zoom_a(1.25, mappa.size / 2), "Avvicina")
	bp.custom_minimum_size = Vector2(40, 36)
	zoom_box.add_child(bp)
	zoom_box.add_child(Tema.bottone("Intera mappa", func(): mappa.centra()))
	zoom_box.add_child(Tema.bottone("Squadra", _centra_squadra, "Inquadra i soldati sulla mappa"))
	bottone_vista = Tema.bottone("", _cambia_linee, "Mostra o nasconde la linea di vista dal soldato scelto e le linee di chi vede chi")
	zoom_box.add_child(bottone_vista)
	zoom_box.add_child(Tema.bottone("Rivedi", _rivedi, "Ripete sulla mappa, passo per passo, l’ultima sequenza di eventi"))
	bottone_3d = Tema.bottone("3D", _cambia_3d, "Passa dalla mappa piatta alla vista in rilievo e ritorno. In 3D: trascina per spostare, tasto destro o due dita per ruotare e inclinare.")
	bottone_3d.custom_minimum_size = Vector2(48, 36)
	zoom_box.add_child(bottone_3d)
	sovra.add_child(zoom_box)
	var info_pc := PanelContainer.new()
	info_pc.add_theme_stylebox_override("panel", Tema.scatola(Color(0.91, 0.87, 0.76, 0.94), Color("7a6c4c"), 1, 2, 8))
	info_pc.offset_left = 10
	info_pc.offset_top = 10
	info_pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_hex = Tema.etichetta("", Tema.testo, 14, Tema.INCHIOSTRO)
	info_hex.custom_minimum_size = Vector2(320, 0)
	info_hex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_pc.add_child(info_hex)
	sovra.add_child(info_pc)
	info_pc.visible = false
	info_hex.set_meta("pannello", info_pc)
	vb.add_child(cornice)
	# Pannello basso: comandi del soldato oppure scheda dell’azione in corso
	var barra := PanelContainer.new()
	barra_azioni = barra
	barra.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	# i box stanno sopra la mappa, ancorati in basso: negli spazi tra un box e l’altro la mappa si vede e si può toccare
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.custom_minimum_size = Vector2(0, 0)
	box_comandi = HBoxContainer.new()
	box_comandi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box_comandi.add_theme_constant_override("separation", 8)
	barra.add_child(box_comandi)
	# CHI AGISCE: la scheda del soldato, come nella colonna di sinistra
	var chi_us := VBoxContainer.new()
	chi_us.add_theme_constant_override("separation", 3)
	chi_us_scheda = VBoxContainer.new()
	chi_us.add_child(chi_us_scheda)
	chi_us_gruppo = Tema.etichetta("", Tema.testo, 12, Tema.KAKI_SPENTO)
	chi_us_gruppo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chi_us.add_child(chi_us_gruppo)
	var chi_box := _box_titolato("CHI AGISCE", COL_CHI, true, chi_us, null, true)
	chi_box.custom_minimum_size = Vector2(CARTA_W + 4, 0)
	var chi_wrap := HBoxContainer.new()
	chi_wrap.add_theme_constant_override("separation", 8)
	chi_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chi_wrap.add_child(chi_box)
	chi_wrap.size_flags_vertical = Control.SIZE_SHRINK_END
	box_chi_us = chi_wrap
	box_comandi.add_child(chi_wrap)
	# AZIONI: titolo, aiuto e comandi a gruppi
	var az := VBoxContainer.new()
	az.add_theme_constant_override("separation", 4)
	titolo_azioni = Tema.etichetta("", Tema.testo_bold, 14, Color("f4efdc"))
	titolo_azioni.clip_text = true
	titolo_azioni.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	titolo_azioni.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aiuto_azioni = Tema.etichetta("", Tema.testo, 12, Tema.KAKI_SPENTO)
	aiuto_azioni.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aiuto_azioni.custom_minimum_size = Vector2(300, 0)
	az.add_child(aiuto_azioni)
	flusso_azioni = HFlowContainer.new()
	flusso_azioni.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flusso_azioni.add_theme_constant_override("h_separation", 6)
	flusso_azioni.add_theme_constant_override("v_separation", 5)
	az.add_child(flusso_azioni)
	var az_box := _box_titolato("AZIONI", COL_AZIONI, false, az, titolo_azioni)
	az_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box_comandi.add_child(az_box)
	box_scheda = _costruisci_scheda()
	box_scheda.visible = false
	box_scheda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_child(box_scheda)
	barra.anchor_left = 0.0
	barra.anchor_right = 1.0
	barra.anchor_top = 1.0
	barra.anchor_bottom = 1.0
	barra.offset_left = 8
	barra.offset_right = -8
	barra.offset_bottom = -8
	barra.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sovra.add_child(barra)
	return vb

func _costruisci_scheda() -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	# CHI AGISCE: ritratto, nome e, per i tedeschi, la carta azione con il paragrafo evidenziato
	var chi := VBoxContainer.new()
	chi.add_theme_constant_override("separation", 3)
	# il numero di paragrafo letto sulla carta, ben visibile, nella barra del titolo
	sch_par_box = PanelContainer.new()
	sch_par_box.add_theme_stylebox_override("panel", Tema.scatola(Color("fff3c4"), Color("5a4a14"), 1, 3, 5))
	sch_par = Tema.etichetta("", Tema.stencil, 13, Color("1c1f16"))
	sch_par_box.add_child(sch_par)
	var testa := HBoxContainer.new()
	sch_testa = testa
	testa.add_theme_constant_override("separation", 8)
	sch_pedina = TextureRect.new()
	sch_pedina.custom_minimum_size = Vector2(52, 52)
	sch_pedina.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sch_pedina.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sch_pedina.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	testa.add_child(sch_pedina)
	var tt := VBoxContainer.new()
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tt.add_theme_constant_override("separation", 1)
	sch_titolo = Tema.etichetta("", Tema.stencil, 16, Color(C_CHIARO))
	sch_titolo.custom_minimum_size = Vector2(130, 0)
	sch_titolo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tt.add_child(sch_titolo)
	sch_sotto = Tema.etichetta("", Tema.testo, 11, Tema.KAKI_SPENTO)
	sch_sotto.custom_minimum_size = Vector2(130, 0)
	sch_sotto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tt.add_child(sch_sotto)
	testa.add_child(tt)
	chi.add_child(testa)
	# carta tedesca: la faccia originale (titolo, immagine, caratteristiche) e sotto la tabella con la casella evidenziata
	sch_faccia = TextureRect.new()
	sch_faccia.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sch_faccia.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sch_faccia.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chi.add_child(sch_faccia)
	sch_tabella = TabellaScript.new()
	sch_tabella.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chi.add_child(sch_tabella)
	sch_us = VBoxContainer.new()
	chi.add_child(sch_us)
	var chi_box := _box_titolato("CHI AGISCE", COL_CHI, true, chi, sch_par_box, true)
	chi_box.custom_minimum_size = Vector2(CARTA_W + 4, 0)
	hb.add_child(chi_box)
	# PERCHÉ: stretto; numero d’azione, motivo e paragrafi letti
	sch_perche = _testo_ricco(12)
	var perche := _box_titolato("PERCHÉ", COL_PERCHE, false, sch_perche)
	sch_perche_titolo = perche.get_meta("titolo")
	perche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	perche.size_flags_stretch_ratio = 1.0
	perche.custom_minimum_size = Vector2(170, 0)
	hb.add_child(perche)
	# COSA SUCCEDE: largo
	sch_esito = _testo_ricco(13)
	sch_esito.scroll_following = true
	var esito := _box_titolato("COSA SUCCEDE", COL_ESITO, false, sch_esito)
	esito.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	esito.size_flags_stretch_ratio = 1.6
	esito.custom_minimum_size = Vector2(250, 0)
	hb.add_child(esito)
	# comandi della riproduzione
	var bt := VBoxContainer.new()
	bt.custom_minimum_size = Vector2(128, 0)
	bt.add_theme_constant_override("separation", 5)
	sch_continua = Tema.bottone("Continua", _premi_continua, "Spazio o Invio")
	sch_continua.custom_minimum_size = Vector2(128, 50)
	sch_continua.add_theme_font_size_override("font_size", 19)
	bt.add_child(sch_continua)
	sch_modo = Tema.bottone("", _cambia_modo, "Passo passo: ti fermi a ogni fase e a ogni soldato. Automatico: scorre da solo.")
	bt.add_child(sch_modo)
	sch_velocita = Tema.bottone("", _cambia_velocita)
	bt.add_child(sch_velocita)
	sch_salta = Tema.bottone("Salta tutto", func(): _salta_tutto = true; _avanti = true, "Mostra subito il risultato finale (Esc)")
	bt.add_child(sch_salta)
	var bt_box := PanelContainer.new()
	bt_box.add_theme_stylebox_override("panel", Tema.pannello_oliva(6))
	bt_box.size_flags_vertical = Control.SIZE_SHRINK_END
	bt_box.add_child(bt)
	hb.add_child(bt_box)
	_aggiorna_bottoni_scheda()
	return hb

# ------------------------------------------------------------------ box con barra colorata e altezza adattiva
## Altezza fissa del contenuto di CHI AGISCE: la carta, tedesca o americana, è sempre alta uguale.
const CHI_ALT := 290.0
const COL_CHI := Color("c9a227")
const COL_PERCHE := Color("4f7186")
const COL_ESITO := Color("9a4b3a")
const COL_AZIONI := Color("5c7a3a")
var barra_azioni: Control
var _adattivi: Array = []       # {ctrl, rtl} dei contenuti che scorrono
var _adatta_pendente := false

## Un box: barra colorata col titolo in cima e sotto il contenuto, che scorre se supera l’altezza massima.
## Un RichTextLabel scorre da sé; qualsiasi altro contenuto viene messo in uno ScrollContainer.
func _box_titolato(titolo: String, colore: Color, scuro: bool, contenuto: Control, extra: Control = null, fisso := false) -> PanelContainer:
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", Tema.pannello_oliva(6))
	pan.size_flags_vertical = Control.SIZE_SHRINK_END
	var vb := VBoxContainer.new()
	pan.add_child(vb)
	vb.add_theme_constant_override("separation", 3)
	var barra_t := PanelContainer.new()
	barra_t.add_theme_stylebox_override("panel", Tema.scatola(colore, colore.lightened(0.3), 1, 3, 5))
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	var l := Tema.etichetta(titolo, Tema.testo_bold, 13, Color("1c1f16") if scuro else Color("f6f1de"))
	if extra == null:
		l.clip_text = true
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(l)
	if extra != null:
		riga.add_child(extra)
	barra_t.add_child(riga)
	vb.add_child(barra_t)
	pan.set_meta("titolo", l)
	if contenuto is RichTextLabel:
		contenuto.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(contenuto)
		_adattivi.append({"ctrl": contenuto, "rtl": true})
	else:
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		contenuto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(contenuto)
		vb.add_child(sc)
		if fisso:
			sc.custom_minimum_size.y = CHI_ALT
		else:
			_adattivi.append({"ctrl": sc, "contenuto": contenuto, "rtl": false})
	return pan

## Chiede di ricalcolare l’altezza del pannello (una sola volta per fotogramma).
func _pianifica_adatta() -> void:
	if _adatta_pendente:
		return
	_adatta_pendente = true
	_adatta_pannello.call_deferred()

func _adatta_pannello() -> void:
	await get_tree().process_frame
	# i contenuti a capo (comandi a gruppi) misurano bene solo a larghezza definitiva: si azzera, si lascia ridisporre, si misura
	for v in _adattivi:
		if not v.rtl and is_instance_valid(v.ctrl) and not v.get("fisso", false):
			(v.ctrl as Control).custom_minimum_size.y = 0.0
	await get_tree().process_frame
	_adatta_pendente = false
	var massimo := clampf(get_viewport().get_visible_rect().size.y * 0.30, 170.0, 300.0)
	for v in _adattivi:
		var c: Control = v.ctrl
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var h := 0.0
		if v.rtl:
			h = float((c as RichTextLabel).get_content_height()) + 4.0
		else:
			h = (v.contenuto as Control).get_combined_minimum_size().y + 2.0
		h = clampf(h, 40.0, massimo)
		if riproducendo:
			# nello stesso passo un box può solo crescere, così la mappa non ballonzola
			h = maxf(h, float(v.get("alt", 0.0)))
			v["alt"] = h
		c.custom_minimum_size.y = h
	await get_tree().process_frame
	mappa.margine_basso = barra_azioni.size.y + 8.0

func _divisore() -> Control:
	var c := ColorRect.new()
	c.color = Color(0.8, 0.7, 0.4, 0.22)
	c.custom_minimum_size = Vector2(2, 0)
	return c

func _colonna_destra() -> Control:
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(360, 0)
	vb.add_theme_constant_override("separation", 6)
	var pp := PanelContainer.new()
	pp.add_theme_stylebox_override("panel", Tema.pannello_oliva(8))
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 2)
	pv.add_child(Tema.titolo("PISTA DEI ROUND", 16, Tema.OTTONE))
	pista = PistaScript.new()
	pv.add_child(pista)
	pp.add_child(pv)
	vb.add_child(pp)
	# Situazione: obiettivi e tedeschi incontrati
	var op := PanelContainer.new()
	op.add_theme_stylebox_override("panel", Tema.pannello_oliva(8))
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 3)
	ov.add_child(Tema.titolo("OBIETTIVI", 15, Tema.OTTONE))
	obiettivi_box = HFlowContainer.new()
	obiettivi_box.add_theme_constant_override("h_separation", 4)
	obiettivi_box.add_theme_constant_override("v_separation", 4)
	ov.add_child(obiettivi_box)
	ov.add_child(Tema.titolo("TEDESCHI INCONTRATI", 15, Tema.OTTONE))
	carte_box = HFlowContainer.new()
	carte_box.add_theme_constant_override("h_separation", 4)
	carte_box.add_theme_constant_override("v_separation", 4)
	ov.add_child(carte_box)
	op.add_child(ov)
	vb.add_child(op)
	# Rapporto
	var rp := PanelContainer.new()
	rp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rp.add_theme_stylebox_override("panel", Tema.carta(10))
	var rv := VBoxContainer.new()
	titolo_rapporto = Tema.titolo("RAPPORTO DI COMBATTIMENTO", 16, Tema.INCHIOSTRO)
	rv.add_child(titolo_rapporto)
	rapporto = _testo_ricco(14, Tema.INCHIOSTRO)
	rapporto.scroll_following = true
	rapporto.selection_enabled = true
	rv.add_child(rapporto)
	rp.add_child(rv)
	vb.add_child(rp)
	return vb

func _costruisci_overlay() -> void:
	velo = ColorRect.new()
	velo.color = Color(0.05, 0.06, 0.04, 0.62)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.visible = false
	velo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(velo)
	finestra = PanelContainer.new()
	finestra.add_theme_stylebox_override("panel", Tema.carta(26))
	finestra.visible = false
	add_child(finestra)
	menu_bersagli = PopupMenu.new()
	menu_bersagli.id_pressed.connect(_scelto_bersaglio)
	add_child(menu_bersagli)

# =================================================================== stato mostrato
## Stato che i pannelli devono mostrare: quello della riproduzione in corso, altrimenti quello reale.
func _S() -> Dictionary:
	return stato_vis if not stato_vis.is_empty() else p.stato_pannelli()

## Casella della pista che sta agendo in uno stato dato ("2de", "1us"…), o "".
func _casella_di(st: Dictionary) -> String:
	if st.get("fase", "") != "round":
		return ""
	var r: Dictionary = st.get("round", {})
	if not r.get("iniziativa_fatta", false):
		return ""
	var v: String = r.get("vantaggio", "de")
	var o := "de" if v == "us" else "us"
	for c in [[2, v], [2, o], [1, v], [1, o]]:
		for x in st.unita.values():
			if x.lato == c[1] and int(x.get("turni", 0)) == c[0] and x.get("slot", "") == "turni" and x.stato in ["attivo", "fuori"]:
				return "%d%s" % [c[0], c[1]]
	return ""

## Fase da accendere nella barra per lo stato reale (fuori dalla riproduzione).
func _chiave_reale() -> String:
	var st := p.stato_pannelli()
	if st.fase != "round":
		return ""
	if int(st.round.get("n", 0)) == 0:
		return "contatto"
	if p.s.pausa == "inizio_round":
		return "fine"
	var c := _casella_di(st)
	return c if c != "" else "iniziativa"

func _unita_vis(lato: String) -> Array:
	var out: Array = []
	for x in _S().unita.values():
		if x.lato == lato:
			out.append(x)
	out.sort_custom(func(a, b): return str(a.lettera) < str(b.lettera))
	return out

# =================================================================== aggiornamento
func _aggiorna_tutto(ricostruisci_log := false) -> void:
	if p != null and mappa.lettera_mappa != "" and mappa.lettera_mappa != p.lettera_mappa().to_lower():
		mappa.imposta_grafica(bool(_pref_grafica.mappa), bool(_pref_grafica.pedine))
	_pulisci_selezione()
	_aggiorna_pannelli()
	_aggiorna_azioni()
	_aggiorna_obiettivi()
	_aggiorna_mappa()
	_aggiorna_rapporto(ricostruisci_log)

## Barra in alto, barra delle fasi, pista e scheda della squadra, dallo stato mostrato.
func _aggiorna_pannelli() -> void:
	var st := _S()
	if not riproducendo:
		_chiave_fase = _chiave_reale()
	fasi.mostra(st, _chiave_fase)
	var casella := _chiave_fase if _chiave_fase in ["2us", "2de", "1us", "1de"] else ""
	pista.mostra(st, casella)
	_aggiorna_barra(st)
	_aggiorna_squadra()

func _pulisci_selezione() -> void:
	selezione = selezione.filter(func(id): return not p.u(id).is_empty() and (p.attivo(p.u(id)) or p.u(id).stato == "fuori"))
	if p.fase_round():
		var di_turno: Array = p.americani_di_turno().map(func(a): return a.id)
		if not p.s.turno.is_empty():
			selezione = [p.s.turno.id]
		elif not di_turno.is_empty():
			selezione = selezione.filter(func(id): return id in di_turno)
			if selezione.is_empty():
				selezione = [di_turno[0]]
		else:
			selezione = []
	if selezione.size() > 1 and p.fase_round():
		selezione = [selezione[0]]

func _aggiorna_barra(st: Dictionary) -> void:
	var cond := int(st.get("condizione", 1))
	var liv := int(p.missione.attivazione.get(str(cond), -1))
	barra_cond.text = ("CONDIZIONE %d · ATT. 0–%d" % [cond, liv]) if liv >= 0 else ("CONDIZIONE %d · NESSUNA ATT." % cond)
	barra_pv.text = "PV %d / %d" % [int(st.get("pv_tot", 0)), int(p.missione.vittoria_pv)]
	var avv: Array = st.get("avvistamenti", [])
	for i in 10:
		var on: bool = i < avv.size() and avv[i]
		var box: PanelContainer = caselle_avv[i]
		box.add_theme_stylebox_override("panel", Tema.scatola(Color("8f2a1e") if on else Color("2a2e21"), Color("c9a24a") if on else Color("596146"), 1, 1, 0))
		(box.get_child(0) as Label).add_theme_color_override("font_color", Color("f6eacb") if on else Tema.KAKI_SPENTO)
		box.tooltip_text = "Avvistamento s%d %s" % [i, "avvenuto" if on else "non ancora avvenuto"]

func _aggiorna_mappa() -> void:
	mappa.selezionati = selezione
	var ev := {}
	var etichette := {}
	var linee: Array = []
	var a: Dictionary = p.u(selezione[0]) if not selezione.is_empty() else {}
	mappa.origine_vista = a.hex if not a.is_empty() else ""
	mappa.postura_vista = a.postura if not a.is_empty() else "standing"
	if not a.is_empty() and p.s.pausa == "" and p.s.fase != "fine" and not riproducendo:
		# chi vede chi: linee dal soldato scelto ai tedeschi che ha in vista
		if a.hex != "" and linee_vista and p.s.fase != "schieramento":
			for g in p.tedeschi_attivi():
				if p.vede_unita(a, g):
					linee.append({"da": a.hex, "a": g.hex, "colore": Color(1.0, 0.45, 0.3, 0.7)})
		if p.s.fase == "schieramento":
			for h in p.esagoni_ingresso():
				ev[h] = Color("8fd16a")
		elif modo == "" and _puo_muovere(a):
			for h in p.destinazioni(a.id):
				ev[h] = Color("8fd16a")
		elif modo in ["mirato", "rapido"]:
			var arma := p.arma_di(a, arma_scelta.get(a.id, ""))
			for g in p.tedeschi_attivi():
				if not arma.is_empty():
					var pr := p.probabilita_tiro(a, arma, g, modo == "mirato")
					if pr.ok:
						ev[g.hex] = Color("e0503c")
						var testo := "%s %d%%" % [g.lettera, (int(pr.prob) + 1) * 10]
						etichette[g.hex] = (str(etichette[g.hex]) + "  " + testo) if etichette.has(g.hex) else testo
		elif modo in ["granata", "satchel"] and a.hex != "":
			for h in E.tutti():
				if E.distanza(a.hex, h) <= 6 and p.probabilita_lancio(a, modo, h).ok:
					ev[h] = Color("e08a3c") if not p.unita_in(h, "de").is_empty() else Color(0.9, 0.55, 0.25, 0.5)
		elif modo == "trascina" and a.hex != "":
			for v in E.vicini(a.hex):
				if p.terreno.costo_movimento(a.hex, v) >= 0:
					ev[v] = Color("8fd16a")
		elif modo == "scialuppa" and a.hex != "":
			for v in E.vicini(a.hex):
				if p.terreno.costo_movimento(a.hex, v) >= 0 and not (p.terreno.tipo(v) in ["water", "stream"]) and not p.terreno.edificio(v):
					ev[v] = Color("8fd16a")
		elif modo in ["cedi", "sveglia"]:
			for x in p.americani_attivi_in_mappa():
				if x.id != a.id and E.distanza(x.hex, a.hex) <= 2:
					ev[x.hex] = Color("6ab0d1")
	mappa.evidenzia = ev
	mappa.etichette = etichette
	mappa.linee = linee
	mappa.queue_redraw()

func _centra_squadra() -> void:
	var esagoni: Array = p.americani_attivi_in_mappa().map(func(x): return x.hex)
	if esagoni.is_empty():
		mappa.vista_iniziale()
	else:
		mappa.assicura_visibili(esagoni + p.tedeschi_attivi().map(func(x): return x.hex))

func _puo_muovere(a: Dictionary) -> bool:
	if p.puo_agire(a) != "":
		return false
	if p.s.fase == "operazioni":
		return true
	return not p.s.turno.is_empty() and p.s.turno.id == a.id and p.s.turno.azione in ["muovi", "muovi_spara", "carica"]

# ------------------------------------------------------------------ squadra
func _aggiorna_squadra() -> void:
	for c in lista_squadra.get_children():
		c.queue_free()
	var in_round: bool = _S().get("fase", "") == "round"
	var di_turno: Array = [] if riproducendo else p.americani_di_turno().map(func(a): return a.id)
	for a in _unita_vis("us"):
		if a.get("artiglieria", false) and a.stato == "rimosso":
			continue
		lista_squadra.add_child(_riga_soldato(a, a.id in selezione and not riproducendo, a.id in di_turno, in_round))

var _volti: Dictionary = {}
## Larghezza della carta mostrata in CHI AGISCE (tedeschi e americani).
const CARTA_W := 206

## Ritratto del soldato (assets/volti/us_<id>.jpg) o, se manca, uno dei volti di riserva per i rimpiazzi.
func _volto(a: Dictionary) -> Texture2D:
	var k := str(a.get("id", a.get("lettera", "")))
	if not _volti.has(k):
		var perc := "res://assets/volti/us_%s.jpg" % k
		if k != "" and not ResourceLoader.exists(perc) and str(a.get("lato", "us")) == "us":
			# soldati senza ritratto proprio (rimpiazzi, pilota, sopravvissuti): uno dei 48 volti di riserva,
			# sempre lo stesso per lo stesso soldato
			perc = "res://assets/volti/rimpiazzi/r%02d.jpg" % (absi(hash(k)) % 48 + 1)
		_volti[k] = load(perc) if k != "" and ResourceLoader.exists(perc) else null
	return _volti[k]

func _riga_soldato(a: Dictionary, sel: bool, turno: bool, in_round: bool) -> Control:
	var pc := PanelContainer.new()
	var colore := Color("efe6cb") if not sel else Color("f4dfa0")
	var bordo := Color("b4a47b") if not sel else Tema.OTTONE
	if turno and not sel:
		bordo = Tema.VERDE_OK
	var st := Tema.scatola(colore, bordo, 2 if (sel or turno) else 1, 3, 6)
	if a.stato in ["morto"]:
		st.bg_color = Color("cfc5ad")
	pc.add_theme_stylebox_override("panel", st)
	pc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pc.gui_input.connect(func(ev): _clic_riga(ev, a.id))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 7)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(hb)
	var tr := TextureRect.new()
	var chiave := "us_" + str(a.lettera) + ("_acc" if a.postura == "crouching" else "")
	tr.texture = mappa.trame.get(chiave, mappa.trame.get("us_" + str(a.lettera)))
	tr.custom_minimum_size = Vector2(34, 34)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if a.stato == "morto":
		tr.modulate = Color(0.5, 0.5, 0.5)
	# A sinistra il volto del soldato e sotto la sua pedina.
	var col_sx := VBoxContainer.new()
	col_sx.add_theme_constant_override("separation", 3)
	col_sx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_sx.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var volto := _volto(a)
	if volto != null:
		var cornice := PanelContainer.new()
		cornice.add_theme_stylebox_override("panel", Tema.scatola(Color("2b2a22"), bordo, 1, 1, 3))
		cornice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var vt := TextureRect.new()
		vt.texture = volto
		vt.custom_minimum_size = Vector2(52, 52)
		vt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		vt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if a.stato == "morto":
			vt.modulate = Color(0.45, 0.45, 0.45)
		elif a.get("ferito", false):
			vt.modulate = Color(1.0, 0.78, 0.74)
		cornice.add_child(vt)
		col_sx.add_child(cornice)
		tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col_sx.add_child(tr)
	hb.add_child(col_sx)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", -1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)
	var r1 := HBoxContainer.new()
	r1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nome := Tema.etichetta("%s · %s" % [a.lettera, str(a.nome).to_upper()], Tema.testo_bold, 15, Tema.INCHIOSTRO)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.clip_text = true
	r1.add_child(nome)
	var dove := ("da schierare" if _S().get("fase", "") == "schieramento" else "fuori mappa") if a.stato == "fuori" else ("uscito" if a.stato == "uscito" else ("dorme" if a.stato == "dorme" else str(a.hex) + (" sopra" if p.piano(a) > 0 else "")))
	r1.add_child(Tema.etichetta(dove, Tema.stencil, 14, Tema.INCHIOSTRO_TENUE))
	vb.add_child(r1)
	var righe: Array = []
	if a.get("senza_carta", false):
		righe.append("Superstite dell’imboscata, da portare in salvo")
	else:
		righe.append("IN %d · PC %d · WS %+d · PM %d" % [int(a.IN), int(a.PC), int(a.WS), p.effettivo_mpa(a)])
	var armi: Array = _armi_soldato(a)
	if not armi.is_empty():
		righe.append(" · ".join(armi))
	var info := Tema.etichetta("\n".join(righe), Tema.testo, 13, Tema.INCHIOSTRO_TENUE)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("line_spacing", -3)
	vb.add_child(info)
	var stati := _chips_soldato(a, in_round)
	if stati.get_child_count() > 0:
		vb.add_child(stati)
	return pc

## Armi e munizioni del soldato, una voce ciascuna.
func _armi_soldato(a: Dictionary) -> Array:
	var armi: Array = []
	for arma in a.armi:
		var n: String = T.ARMI.get(arma.tipo, {}).get("breve", arma.tipo)
		if arma.tipo in ["satchel"]:
			n = "Carica" + (" pronta" if arma.preparata else "")
		elif arma.tipo == "bazooka":
			n = "Bazooka %s (%d)" % ["carico" if arma.preparata else "scarico", int(a.munizioni.get("bazooka", 0))]
		else:
			n += " (%d)" % int(a.munizioni.get(arma.tipo, 0))
		if arma.inceppata:
			n += " INCEPPATA"
		if arma.rotta:
			n += " ROTTA"
		armi.append(n)
	var gr := int(a.munizioni.get("granata", 0))
	if gr > 0:
		armi.append("%d granat%s" % [gr, "a" if gr == 1 else "e"])
	return armi

## Chip di stato del soldato (postura, ferito, comando, panico…).
func _chips_soldato(a: Dictionary, in_round: bool) -> HFlowContainer:
	var stati := HFlowContainer.new()
	stati.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stati.add_theme_constant_override("h_separation", 3)
	stati.add_theme_constant_override("v_separation", 2)
	if a.get("comandante", false):
		stati.add_child(_chip("comandante", Color("7a6226")))
	if int(a.get("paracadute", 0)) > 0:
		stati.add_child(_chip("paracadute %d" % int(a.paracadute), Color("5a4f7a")))
	if int(a.get("documenti", 0)) > 0:
		stati.add_child(_chip("documenti", Color("7a6226")))
	if a.get("carro_us", false):
		if a.get("ia_sherman", false):
			stati.add_child(_chip("non ai tuoi ordini", Color("5a4f7a")))
		if a.stato == "fuori" and a.has("ingresso_18"):
			stati.add_child(_chip("entra da %s" % str(a.ingresso_18), Color("50604a")))
	elif a.stato == "attivo" or a.stato == "fuori":
		stati.add_child(_chip(T.NOMI_POSTURA[a.postura], Color("6b6248")))
	if a.get("in_jagd", false):
		stati.add_child(_chip("nel Jagdpanther", Color("50604a")))
	if a.get("sotto_ponte", false):
		stati.add_child(_chip("sotto il ponte", Color("50604a")))
	if a.get("berserk", false) and a.stato == "attivo":
		stati.add_child(_chip("FUORI DI TESTA", Tema.ROSSO))
	if a.ferito and a.stato == "attivo":
		stati.add_child(_chip("FERITO", Tema.ROSSO))
	if a.stato == "attivo" and a.hex != "" and not riproducendo and not a.get("panico", false) and not a.get("senza_carta", false) and not a.get("carro_us", false) and not a.has("autista_camion"):
		var vivo := p.u(str(a.id))
		if not vivo.is_empty() and vivo.stato == "attivo":
			if p.in_comando(vivo):
				stati.add_child(_chip("in comando", Color("3f6b2f")))
			else:
				stati.add_child(_chip("FUORI COMANDO", Color("9a3b1e")))
	match a.stato:
		"incapacitato":
			stati.add_child(_chip("INCAPACITATO", Tema.ROSSO))
		"morto":
			stati.add_child(_chip("UCCISO", Color("2a2a2a")))
		"uscito":
			stati.add_child(_chip("USCITO DALLA MAPPA", Color("50604a")))
	if in_round and (a.stato == "attivo" or a.stato == "fuori"):
		if a.get("panico", false):
			stati.add_child(_chip("PANICO", Tema.ROSSO))
		elif not a.get("consapevole", false):
			stati.add_child(_chip("inconsapevole", Color("55554a")))
		elif a.get("slot", "") == "turni" and int(a.get("turni", 0)) > 0:
			stati.add_child(_chip("%d turn%s" % [int(a.turni), "o" if int(a.turni) == 1 else "i"], Tema.VERDE_OK))
		elif _S().get("round", {}).get("iniziativa_fatta", false):
			stati.add_child(_chip("ha finito", Color("7a735a")))
		else:
			stati.add_child(_chip("consapevole", Color("4f6a3a")))
	if not a.get("prigionieri", []).is_empty():
		stati.add_child(_chip("%d prigionier%s" % [a.prigionieri.size(), "o" if a.prigionieri.size() == 1 else "i"], Color("49586b")))
	return stati

## Carta americana, nello stile di quelle tedesche: titolo, immagine sopra, caratteristiche sotto.
func _carta_americana(a: Dictionary, in_chi := false) -> Control:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(CARTA_W, 0)
	pc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", Tema.scatola(Color("0d0d0b"), Color("3c4a2a"), 2, 7, 0))
	if in_chi:
		pc.custom_minimum_size.y = CHI_ALT
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(vb)
	# titolo
	var tit := PanelContainer.new()
	tit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tit.add_theme_stylebox_override("panel", Tema.scatola(Color("6b7b45"), Color.TRANSPARENT, 0, 6, 6))
	var th := HBoxContainer.new()
	th.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n1 := Tema.etichetta("US %s" % a.lettera, Tema.stencil, 16, Color("f4f0dc"))
	th.add_child(n1)
	var n2 := Tema.etichetta(str(a.nome).to_upper(), Tema.testo_bold, 15, Color("f4f0dc"))
	n2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	th.add_child(n2)
	tit.add_child(th)
	vb.add_child(tit)
	# immagine
	var volto := _volto(a)
	var img := TextureRect.new()
	img.texture = volto
	img.custom_minimum_size = Vector2(CARTA_W, 104)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.size_flags_vertical = Control.SIZE_EXPAND_FILL
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if a.stato == "morto":
		img.modulate = Color(0.45, 0.45, 0.45)
	elif a.get("ferito", false):
		img.modulate = Color(1.0, 0.8, 0.76)
	vb.add_child(img)
	# caratteristiche
	var strip := PanelContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_stylebox_override("panel", Tema.scatola(Color("6b7b45"), Color.TRANSPARENT, 0, 0, 4))
	var sl := Tema.etichetta("IN %d   PC %d   WS %+d   PM %d" % [int(a.IN), int(a.PC), int(a.WS), p.effettivo_mpa(a)] if not a.get("senza_carta", false) else "Superstite da portare in salvo",
		Tema.testo_bold, 14, Color("f4f0dc"))
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.clip_text = true
	strip.add_child(sl)
	vb.add_child(strip)
	var basso := PanelContainer.new()
	basso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	basso.add_theme_stylebox_override("panel", Tema.scatola(Color("0d0d0b"), Color.TRANSPARENT, 0, 0, 6))
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 3)
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	basso.add_child(bv)
	var armi: Array = _armi_soldato(a)
	var dove := "fuori mappa" if a.stato == "fuori" else ("uscito" if a.stato == "uscito" else str(a.hex) + (" · piano superiore" if p.piano(a) > 0 else ""))
	var l_armi := Tema.etichetta((" · ".join(armi) if not armi.is_empty() else "Nessuna arma") + "\n" + dove, Tema.testo, 12, Color("e9e3cc"))
	l_armi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_armi.custom_minimum_size = Vector2(CARTA_W - 12, 0)
	bv.add_child(l_armi)
	var chips := _chips_soldato(a, _S().get("fase", "") == "round")
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bv.add_child(chips)
	vb.add_child(basso)
	return pc

func _chip(testo: String, colore: Color) -> Control:
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", Tema.scatola(colore, Color.TRANSPARENT, 0, 2, 5))
	var l := Tema.etichetta(testo, Tema.testo_bold, 12, Color("f6efdc"))
	pc.add_child(l)
	return pc

func _clic_riga(ev: InputEvent, id: String) -> void:
	if not (ev is InputEventMouseButton) or not ev.pressed or ev.button_index != MOUSE_BUTTON_LEFT or riproducendo:
		return
	var a := p.u(id)
	var multi: bool = ev.shift_pressed or ev.ctrl_pressed or ev.meta_pressed
	if multi and p.s.fase in ["operazioni", "schieramento"] and not selezione.is_empty():
		if id in selezione:
			selezione.erase(id)
		else:
			selezione.append(id)
	else:
		selezione = [id]
	modo = ""
	if a.hex != "":
		if not _visibile_su_mappa(a.hex):
			mappa.centra_su(a.hex)
	_aggiorna_tutto()

func _visibile_su_mappa(h: String) -> bool:
	var c: Vector2 = mappa.posizione_schermo(h)
	return Rect2(Vector2(40, 40), mappa.size - Vector2(80, 80)).has_point(c)

# ------------------------------------------------------------------ obiettivi e tedeschi
func _aggiorna_obiettivi() -> void:
	for c in obiettivi_box.get_children():
		c.queue_free()
	var righe: Array = p.righe_obiettivi()
	for r in righe:
		var c := _chip(("fatto: " if r[0] else "") + str(r[1]), Color("3f6b2f") if r[0] else Color("3a3f2c"))
		c.tooltip_text = r[2]
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		obiettivi_box.add_child(c)
	for c in carte_box.get_children():
		c.queue_free()
	var incontrati: Array = p.tedeschi()
	if incontrati.is_empty():
		carte_box.add_child(Tema.etichetta("Nessuno, per ora.", Tema.testo, 14, Tema.KAKI_SPENTO))
	for g in incontrati:
		var stato: String = {"attivo": g.hex, "morto": "ucciso", "incapacitato": "incapac.", "catturato": "catturato", "arreso": "arreso", "rimosso": "dileguato", "uscito": "uscito"}.get(g.stato, g.stato)
		var b := Tema.bottone("%s · %s" % [g.lettera, stato], func(): _mostra_carta(g), "Tedesco %d, %s%s. Tocca per vedere la carta." % [int(g.num), str(g.nome).to_lower(), (" · reazione speciale " + g.reazione) if g.reazione != "" else ""])
		b.icon = mappa.trame.get("ge_" + str(g.lettera))
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 24)
		b.add_theme_font_size_override("font_size", 14)
		if not p.in_mappa(g):
			b.modulate = Color(0.62, 0.62, 0.62)
		carte_box.add_child(b)
	if p.numero == 1 and p.u("J").get("stato", "") != "":
		carte_box.add_child(Tema.bottone("J · pilota", func(): _mostra_carta(p.u("J")), "Pilota britannico"))

# =================================================================== comandi
func _aggiorna_azioni() -> void:
	_pianifica_adatta()
	box_scheda.visible = riproducendo
	box_comandi.visible = not riproducendo
	if riproducendo:
		return
	box_chi_us.visible = false
	for c in flusso_azioni.get_children():
		c.queue_free()
	_gruppo_box = null
	aiuto_azioni.add_theme_color_override("font_color", Tema.KAKI_SPENTO)
	var s := p.s
	if s.fase == "fine":
		titolo_azioni.text = "MISSIONE CONCLUSA"
		aiuto_azioni.text = "Totale %d PV: %s." % [int(s.fine.get("totale", 0)), "vittoria" if s.fine.get("vinta", false) else "sconfitta"]
		_b("Resoconto finale", _mostra_fine)
		_b("Nuova partita", _chiedi_nuova)
		_tut_fase.call_deferred()
		return
	if s.fase == "schieramento":
		_azioni_schieramento()
		_tut_fase.call_deferred()
		return
	if s.pausa != "":
		# Si arriva qui solo riprendendo una partita salvata a metà di una sequenza.
		var testi := {"inizio_round": ["IL NEMICO È IN VISTA", "Sta per iniziare il prossimo Round: consapevolezza, evento, iniziativa e poi i turni."],
			"azioni_tedesche": ["I TEDESCHI HANNO AGITO", "Il Round prosegue con la casella successiva della pista."],
			"azioni_sherman": ["GLI SHERMAN HANNO AGITO", "Gli Sherman di rinforzo non sono ai tuoi ordini: hanno seguito i loro paragrafi. Ora tocca ai tuoi soldati."],
			"fine_round": ["FINE DEL ROUND", "Si chiude il Round e si controlla se restano tedeschi attivi."]}
		var tx: Array = testi.get(s.pausa, ["IN PAUSA", ""])
		titolo_azioni.text = tx[0]
		aiuto_azioni.text = tx[1]
		if s.pausa == "inizio_round" and p.ph.m18.decisione_pendente():
			titolo_azioni.text = "LA DECISIONE"
			aiuto_azioni.text = "Si può respingere l’assalto tedesco o la squadra deve ripiegare sulle linee americane a ovest? Decidi prima di cominciare il Round."
			_gruppo("DECISIONE")
			var t1 := _b("Tieni la posizione (992)", func(): _esito(p.esegui_scelta("992")), "Condizione 5: 36 PV per vincere; 1 PV per ogni americano attivo a est del fiume alla fine.")
			t1.custom_minimum_size = Vector2(240, 44)
			var t2 := _b("Ripiega verso ovest (994)", func(): _esito(p.esegui_scelta("994")), "Condizione 6: 30 PV per vincere; 2 PV per ogni americano che esce dal bordo ovest (A19–Y19).")
			t2.custom_minimum_size = Vector2(240, 44)
			_azioni_missione()
			return
		var c := _b("Prosegui", _prosegui, "Spazio o Invio")
		c.custom_minimum_size = Vector2(190, 44)
		_azioni_missione()
		return
	if selezione.is_empty():
		titolo_azioni.text = "NESSUN SOLDATO SCELTO"
		if p.fase_round():
			aiuto_azioni.text = "Nessun americano può agire in questo momento."
			_b("Prosegui", _prosegui)
		else:
			aiuto_azioni.text = "Scegli un soldato nella scheda della squadra o sulla mappa."
		_azioni_missione()
		return
	var a := p.u(selezione[0])
	var nomi: Array = selezione.map(func(id): return p.u(id).lettera)
	var dove: String = "fuori mappa" if a.stato == "fuori" else a.hex + (" (piano superiore)" if p.piano(a) > 0 else "")
	var prefisso := ""
	if p.fase_round() and p.puo_agire(a, true) == "":
		prefisso = "TOCCA A TE: "
	_chi_us_mostra(a, nomi)
	if prefisso != "":
		_centra_agente(a.id, a.hex)
	if selezione.size() > 1:
		titolo_azioni.text = "GRUPPO %s · %s · %s" % [", ".join(nomi), dove, T.NOMI_POSTURA[a.postura]]
	elif prefisso != "":
		titolo_azioni.text = "TOCCA A TE"
	else:
		titolo_azioni.text = "AZIONI DI %s" % str(a.nome).to_upper()
	var err := p.puo_agire(a, true)
	if p.s.fase == "operazioni":
		_azioni_operazioni(a)
	elif err != "":
		aiuto_azioni.text = err
	elif int(a.get("paracadute", 0)) > 0:
		_azioni_paracadute(a)
	elif a.get("artiglieria", false):
		_azioni_mortai(a)
	else:
		_azioni_round(a)
	_azioni_missione()
	if _ultimo_esito != "":
		aiuto_azioni.text = _ultimo_esito + "\n" + aiuto_azioni.text
	_tut_fase.call_deferred()

## CHI AGISCE per gli americani: carta nello stile di quelle tedesche (immagine sopra, caratteristiche sotto).
## Quando tocca a un soldato o a un tedesco, la mappa si centra su di lui (una volta per ogni suo turno).
var _agente_centrato := ""

func _centra_agente(id: String, hex: String) -> void:
	var chiave := "%s@%s" % [id, hex]
	if hex == "" or chiave == _agente_centrato:
		return
	_agente_centrato = chiave
	mappa.centra_su(hex)

func _chi_us_mostra(a: Dictionary, nomi: Array) -> void:
	for c in chi_us_scheda.get_children():
		c.queue_free()
	box_chi_us.visible = not a.is_empty()
	if a.is_empty():
		return
	chi_us_scheda.add_child(_carta_americana(a, true))
	chi_us_gruppo.text = "" if nomi.size() <= 1 else "Si muove con %s." % ", ".join(nomi.slice(1))
	chi_us_gruppo.visible = chi_us_gruppo.text != ""

var _gruppo_box: HBoxContainer
var bottone_vista: Button
var linee_vista := true

func _cambia_linee() -> void:
	linee_vista = not linee_vista
	_salva_preferenze()
	_applica_linee()
	if not riproducendo:
		_aggiorna_mappa()

func _applica_linee() -> void:
	mappa.mostra_vista = linee_vista
	if not linee_vista:
		mappa.linee = []
	mappa.queue_redraw()
	if bottone_vista != null:
		bottone_vista.text = "Linee di vista: sì" if linee_vista else "Linee di vista: no"

func _b(testo: String, cb: Callable, tip := "", attivo := true) -> Button:
	var b := Tema.bottone(testo, cb, tip)
	b.disabled = not attivo
	b.custom_minimum_size = Vector2(0, 36)
	if _gruppo_box != null and is_instance_valid(_gruppo_box):
		_gruppo_box.add_child(b)
	else:
		flusso_azioni.add_child(b)
	return b

## Gruppo di comandi con la sua etichetta (Postura, Movimento, Fuoco…): va a capo tutto insieme.
func _gruppo(testo: String) -> void:
	_gruppo_box = HBoxContainer.new()
	_gruppo_box.add_theme_constant_override("separation", 6)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Tema.scatola(Color("262a1d"), Color("4d5538"), 1, 3, 6))
	pc.add_child(_gruppo_box)
	var l := Tema.etichetta(testo, Tema.testo_bold, 12, Tema.OTTONE)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gruppo_box.add_child(l)
	flusso_azioni.add_child(pc)

func _azioni_posture(a: Dictionary, costo := "") -> void:
	if a.get("carro_us", false):
		return
	_gruppo("POSTURA")
	if p.ss.in_acqua(a) and not a.get("aggrappato", false):
		var su := _b("In superficie", func(): _esito(p.cambia_postura(a.id, "standing")), "In superficie si vede e si spara (solo di rapido); il cambio è gratuito.", a.postura != "standing")
		var giu := _b("Sott’acqua", func(): _esito(p.cambia_postura(a.id, "prone")), "Sott’acqua si vede e si è visti solo nell’esagono e in quelli adiacenti; non si spara.", a.postura != "prone" and p.ss.sommozzatore(a))
		for bx in [su, giu]:
			if bx.disabled and ((bx == su and a.postura == "standing") or (bx == giu and a.postura == "prone")):
				bx.add_theme_stylebox_override("disabled", Tema.scatola(Color("55603f"), Tema.OTTONE, 1, 3, 10))
				bx.add_theme_color_override("font_disabled_color", Color(C_CHIARO))
		return
	for k in ["standing", "crouching", "prone"]:
		var b := _b(_maiuscola(T.NOMI_POSTURA[k]) + costo, func(): _esito(p.cambia_postura(a.id, k)), "", a.postura != k and a.hex != "")
		if a.postura == k:
			b.text = _maiuscola(T.NOMI_POSTURA[k])
			b.add_theme_stylebox_override("disabled", Tema.scatola(Color("55603f"), Tema.OTTONE, 1, 3, 10))
			b.add_theme_color_override("font_disabled_color", Color(C_CHIARO))

func _maiuscola(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)

## Schieramento iniziale: si dispongono i soldati sul margine nord, poi si dà il via.
func _azioni_schieramento() -> void:
	if p.mo.sbarramento():
		titolo_azioni.text = "CONDIZIONE 1 · LO SBARRAMENTO"
		aiuto_azioni.text = "La squadra non entra subito: quattordici tedeschi avanzano sulla mappa A dalla riga 19 e tu " \
			+ "dirigi i mortai, due colpi per turno. Quando i tedeschi saranno usciti o fuori combattimento, la squadra " \
			+ "entrerà in città sulla mappa B."
		_gruppo("VIA")
		var via_m := _b("Inizia la missione", func(): _esito(p.inizia_missione()))
		via_m.custom_minimum_size = Vector2(220, 44)
		return
	var tutti: Array = p.americani().filter(func(x): return x.stato in ["attivo", "fuori"])
	var fuori: Array = tutti.filter(func(x): return x.hex == "")
	var dentro := tutti.size() - fuori.size()
	titolo_azioni.text = "SCHIERAMENTO · %d di %d soldati sulla mappa" % [dentro, tutti.size()]
	var scelti: Array = selezione.map(func(id): return p.u(id).lettera)
	aiuto_azioni.text = "Scegli i soldati nella scheda a sinistra e tocca un esagono verde d’ingresso (" + p.testo_ingresso() + "). Puoi spostarli quante volte vuoi: nessuna carta viene letta e il nemico non reagisce finché non dai il via. Chi lasci fuori potrà entrare più tardi."
	if not scelti.is_empty():
		aiuto_azioni.text = "Scelti: %s. " % ", ".join(scelti) + aiuto_azioni.text
	_gruppo("SCEGLI")
	_b("Tutti", func(): selezione = tutti.map(func(x): return x.id); _aggiorna_tutto(), "Sceglie tutta la squadra: un tocco su un esagono li mette insieme")
	_b("Quelli ancora fuori (%d)" % fuori.size(), func(): selezione = fuori.map(func(x): return x.id); _aggiorna_tutto(), "", not fuori.is_empty())
	_b("Aggiungi il prossimo", _aggiungi_prossimo, "Aggiunge alla scelta il prossimo soldato ancora fuori", not fuori.filter(func(x): return not (x.id in selezione)).is_empty())
	if p.ph.mg_jeep_possibile():
		_gruppo("EQUIPAGGIAMENTO")
		var mg_si: bool = p.ph.mg_jeep_scelta()
		var bm := _b(("MG media sulla jeep 1: sì" if mg_si else "MG media sulla jeep 1: no"), func(): p.ph.scegli_mg_jeep(not mg_si); _aggiorna_tutto(),
			"Una mitragliatrice media montata sulla jeep 1 (al posto del BAR di G): la usa il passeggero 1, gli altri passeggeri la assistono, l’autista no. Se la jeep è distrutta, lo è anche la mitragliatrice.")
		if mg_si:
			bm.add_theme_color_override("font_color", Tema.OTTONE)
	_gruppo("SPOSTA")
	var sulla_mappa: Array = selezione.filter(func(id): return p.u(id).hex != "")
	_b("Rimetti fuori mappa", func(): p.schiera(sulla_mappa, ""); _salva(); _aggiorna_tutto(), "", not sulla_mappa.is_empty())
	_gruppo("VIA")
	var via := _b("Inizia la missione", func(): _esito(p.inizia_missione()), "La squadra entra davvero: si legge la carta della Condizione per ogni esagono occupato", dentro > 0)
	via.custom_minimum_size = Vector2(220, 44)
	via.add_theme_font_size_override("font_size", 19)
	if dentro > 0:
		via.add_theme_color_override("font_color", Color("fff3c4"))
		via.add_theme_stylebox_override("normal", Tema.scatola(Color("6b5a22"), Tema.OTTONE, 2, 3, 10))

func _aggiungi_prossimo() -> void:
	for x in p.americani():
		if x.stato == "fuori" and not (x.id in selezione) and not x.get("carro_us", false):
			selezione.append(x.id)
			break
	_aggiorna_tutto()

func _azioni_operazioni(a: Dictionary) -> void:
	if a.stato == "fuori":
		aiuto_azioni.text = "Tocca un esagono verde d’ingresso (" + p.testo_ingresso() + ") per entrare. Ogni esagono raggiunto fa leggere la carta della Condizione."
	else:
		aiuto_azioni.text = "Tocca un esagono verde adiacente per muovere%s. Nelle Operazioni non ci sono limiti di movimento." % (" il gruppo" if selezione.size() > 1 else "")
		var vc: Dictionary = p.veicoli.di(a)
		if not vc.is_empty() and not vc.get("occupanti", []).is_empty() and str(vc.occupanti[0]) != a.id:
			aiuto_azioni.text = "%s è passeggero della %s: la muove chi la guida (%s). Selezionalo per spostare tutti." % [a.id, vc.nome, str(vc.occupanti[0])]
			if p.veicoli.e_canoa(vc) and not p.veicoli.spiaggiata(vc):
				aiuto_azioni.text += " Si scende solo con la canoa arenata a riva."
	if a.hex != "" and selezione.size() == 1:
		_azioni_posture(a)
	if a.hex != "":
		var compagni: Array = p.unita_in(a.hex, "us").filter(func(x): return x.postura == a.postura and p.veicoli.di(x).is_empty() == p.veicoli.di(a).is_empty() \
			and p.piano(x) == p.piano(a) and x.get("galleria", false) == a.get("galleria", false))
		if compagni.size() > 1:
			_gruppo("GRUPPO")
			if selezione.size() > 1:
				_b("Solo %s" % a.lettera, func(): selezione = [a.id]; _aggiorna_tutto())
			else:
				_b("Tutti quelli nell’esagono (%d)" % compagni.size(), func(): selezione = compagni.map(func(x): return x.id); _aggiorna_tutto(), "Muovi insieme i soldati nello stesso esagono e nella stessa postura")
	else:
		var fuori: Array = p.americani().filter(func(x): return x.stato == "fuori" and not x.get("carro_us", false))
		if fuori.size() > 1:
			_gruppo("GRUPPO")
			if selezione.size() > 1:
				_b("Solo %s" % a.lettera, func(): selezione = [a.id]; _aggiorna_tutto())
			else:
				_b("Tutti quelli fuori mappa (%d)" % fuori.size(), func(): selezione = fuori.map(func(x): return x.id); _aggiorna_tutto(), "Entrano insieme nello stesso esagono")
	if selezione.size() > 1:
		return
	_azioni_equipaggiamento(a)

func _azioni_equipaggiamento(a: Dictionary) -> void:
	if a.hex == "":
		return
	_gruppo("EQUIPAGGIAMENTO")
	var ogg := p.oggetti_disponibili(a.id).filter(func(v): return v.da == "terra" or not p.attivo(p.u(str(v.da))))
	_b("Equipaggiamento" + (" (%d da raccogliere)" % ogg.size() if not ogg.is_empty() else ""), func(): _finestra_equipaggiamento(a.id))
	_bottoni_veicolo(a)
	_bottoni_ponte(a)
	var bz := p.arma_di(a, "bazooka")
	if not bz.is_empty() and not bz.preparata:
		_b("Carica il bazooka", func(): _esito(p.prepara(a.id, "bazooka")), "Serve un razzo; resta carico finché non spara.")
	var sc := p.arma_di(a, "satchel")
	if not sc.is_empty() and not sc.preparata:
		_b("Prepara la carica", func(): _esito(p.prepara(a.id, "satchel")))
	for arma in a.armi:
		if arma.inceppata:
			_b("Disinceppa: " + T.ARMI[arma.tipo].breve, func(): _esito(p.disinceppa(a.id, arma.tipo)))
	var inattivi: Array = [] if a.hex == "" else p.unita_in(a.hex, "us", false).filter(func(x): return x.stato in ["incapacitato", "morto"])
	if not inattivi.is_empty():
		_b("Trascina " + inattivi[0].lettera, func(): modo = "trascina"; _aggiorna_tutto(), "Poi tocca l’esagono adiacente. Il soldato deve essere in piedi.")
		if p.e_uscita(a.hex):
			_b("Esci trascinando " + inattivi[0].lettera, func(): _esito(p.trascina(a.id, inattivi[0].id, "USCITA")))
	if p.numero == 1 and a.hex == "R15" and p.s.pilota == "intrappolato":
		_b("Libera il pilota", func(): _esito(p.libera_pilota(a.id)), "Durante le Operazioni costa un controllo Evento; nei Round due azioni.")
	if p.e_uscita(a.hex) and not a.get("carro_us", false):
		_b("Esci dalla mappa", func(): _conferma("Uscire dalla mappa?", "%s lascia il campo e non potrà rientrare. Se tutti i soldati attivi escono dalla mappa la missione termina." % p.nome(a), func(): _esito(p.esci(a.id))))

## Missione 4: chi ha ancora il paracadute addosso può solo cambiare postura, toglierlo o passare.
func _azioni_paracadute(a: Dictionary) -> void:
	var t: Dictionary = p.s.turno if (not p.s.turno.is_empty() and p.s.turno.id == a.id) else {}
	var cambio: bool = t.get("cambio_libero", not a.ferito) if not t.is_empty() else not a.ferito
	var usato: bool = str(t.get("azione", "")) != ""
	if usato:
		aiuto_azioni.text = "%s ha già speso l’azione di questo turno: potrà togliersi il paracadute nel prossimo turno." % a.nome
	elif a.postura == "prone":
		aiuto_azioni.text = "%s ha ancora il paracadute (%d azioni per toglierlo). Prima mettiti accovacciato o in piedi%s, poi «Togli il paracadute»." % [a.nome, int(a.paracadute), "" if cambio else " (da ferito costa l’azione: lo toglierai nel turno dopo)"]
	else:
		aiuto_azioni.text = "%s ha ancora il paracadute: servono %d azioni per toglierlo; finché non l’ha tolto non può fare altro." % [a.nome, int(a.paracadute)]
	if not usato:
		_azioni_posture(a, "" if cambio else " (azione)")
		_gruppo("PARACADUTE")
		_b("Togli il paracadute (%d)" % int(a.paracadute), func(): _esito(p.togli_paracadute(a.id)), "Un’azione; ne servono due in tutto.", a.postura != "prone" and not a.panico)
	_gruppo("FINE")
	if usato:
		_b("Fine del turno", func(): _esito(p.fine_azione(a.id)))
	else:
		_b("Passa il turno", func(): _esito(p.passa(a.id)))

func _azioni_round(a: Dictionary) -> void:
	var t: Dictionary = p.s.turno if (not p.s.turno.is_empty() and p.s.turno.id == a.id) else {}
	var azione: String = t.get("azione", "")
	var cambio: bool = t.get("cambio_libero", not a.ferito) if not t.is_empty() else not a.ferito
	var di_turno: Array = p.americani_di_turno()
	if azione in ["muovi", "muovi_spara", "carica"]:
		var testi := {"muovi": "Movimento", "muovi_spara": "Movimento e tiro rapido", "carica": "Carica d’assalto"}
		aiuto_azioni.text = "%s: restano %d punti movimento%s. Tocca un esagono verde; da accovacciato si striscia di un solo esagono." % [testi[azione], int(t.mp), " e il cambio di postura gratuito" if cambio else ""]
		_azioni_posture(a, "" if cambio else " (1 PM)")
		if azione == "muovi_spara" and int(t.spari) == 0:
			_bottoni_fuoco(a, false)
		if azione == "carica":
			var qui: Array = p.unita_in(a.hex, "de")
			if not qui.is_empty():
				_gruppo("ASSALTO")
			for g in qui:
				_b("Assalta %s per uccidere" % g.lettera, func(): _esito(p.assalta(a.id, g.id, "uccidi")))
				_b("Assalta %s per catturare" % g.lettera, func(): _esito(p.assalta(a.id, g.id, "cattura")))
		if azione in ["muovi", "muovi_spara"] and not p.veicoli.di(a).is_empty():
			_gruppo("MEZZO")
			_bottoni_veicolo(a)
		if azione != "carica" or p.unita_in(a.hex, "de").is_empty():
			_gruppo("FINE")
			_b("Fine movimento", func(): _esito(p.fine_azione(a.id)) if azione != "carica" else _annulla_carica(a))
		return
	if azione == "rapido":
		aiuto_azioni.text = "Secondo tiro rapido: tocca un bersaglio rosso sulla mappa, oppure termina."
		_bottoni_fuoco(a, false)
		_gruppo("FINE")
		_b("Termina l’azione", func(): _esito(p.fine_azione(a.id)))
		return
	var altri: Array = di_turno.filter(func(x): return x.id != a.id).map(func(x): return x.lettera)
	var turni := int(a.turni)
	aiuto_azioni.text = "%s ha %d turn%s: in ogni turno un cambio di postura%s e una sola azione.%s" % [a.nome, turni, "o" if turni == 1 else "i",
		" gratuito" if cambio else " (1 PM, è ferito)", (" Nella stessa casella possono agire anche " + ", ".join(altri) + ": scegli tu l’ordine.") if not altri.is_empty() else ""]
	if a.stato == "fuori" and int(a.get("attesa", 0)) > 0:
		_gruppo("FUORI MAPPA")
		_b("Si prepara (ancora %d azion%s)" % [int(a.attesa), "e" if int(a.attesa) == 1 else "i"], func(): _esito(p.scegli_azione(a.id, "muovi")), "Si sta svegliando e vestendo: ogni azione spesa fuori mappa lo avvicina all’ingresso in Y8.")
		_gruppo("FINE")
		_b("Passa", func(): _esito(p.passa(a.id)))
		return
	if str(a.get("bloccato", "")) != "":
		_gruppo("MOVIMENTO")
		_b("Esci %s" % ("dall’acqua" if a.bloccato == "acqua" else "dalla neve"), func(): _esito(p.scegli_azione(a.id, "muovi")), "Serve un’azione intera; poi il soldato agisce normalmente.")
		_gruppo("FINE")
		_b("Passa", func(): _esito(p.passa(a.id)))
		return
	if a.stato == "fuori":
		_gruppo("MOVIMENTO")
		_b("Entra sulla mappa", func(): _esito(p.scegli_azione(a.id, "muovi")), "Spendi i punti movimento per il primo esagono d’ingresso (%s)." % p.testo_ingresso())
		_gruppo("FINE")
		_b("Passa", func(): _esito(p.passa(a.id)))
		return
	_azioni_posture(a, "" if cambio else " (1 PM)")
	_gruppo("MOVIMENTO")
	if p.veicoli.e_autista(a):
		var veic: Dictionary = p.veicoli.di(a)
		var mm: Dictionary = p.veicoli.MODELLI[veic.modello]
		_b("Guida la %s (%d–%d PM)" % [veic.nome, int(mm.lenta), int(mm.veloce)], func(): _esito(p.scegli_azione(a.id, "muovi")), "Fino a %d PM senza rischi; oltre si fa un controllo d’incidente. Tutti a bordo si muovono insieme." % int(mm.lenta))
	else:
		_b("Nuota (%d PM)" % p.effettivo_mpa(a) if p.ss.in_acqua(a) else "Muovi (%d PM)" % p.effettivo_mpa(a), func(): _esito(p.scegli_azione(a.id, "muovi")), "In acqua ogni esagono costa 2 PM." if p.ss.in_acqua(a) else "Spendi i punti movimento secondo il terreno.", a.postura != "prone" or p.ss.nuota(a))
	_bottoni_veicolo(a)
	if p.veicoli.di(a).is_empty():
		_b("Muovi e spara", func(): _esito(p.scegli_azione(a.id, "muovi_spara")), "Metà dei PM e un tiro rapido, prima o dopo.", a.postura != "prone")
		_b("Carica d’assalto", func(): _esito(p.scegli_azione(a.id, "carica")), "Muovi con metà dei PM ed entra nell’esagono nemico per assaltare (−3).", a.postura == "standing")
	_bottoni_fuoco(a, true)
	if not _armi_con_bersagli(a, p.armi_da_fuoco(a).filter(func(x): return x.tipo != "bazooka"), false).is_empty():
		_b("Due tiri rapidi", func(): _imposta_modo(a, "rapido"), "Due tiri rapidi (−2 ciascuno), anche a bersagli diversi.", a.postura != "prone")
	if int(a.munizioni.get("granata", 0)) > 0:
		_b("Granata (%d)" % int(a.munizioni.granata), func(): _imposta_modo(a, "granata"), "In piedi fino a 6 esagoni, accovacciato fino a 3.", a.postura != "prone")
	var sc := p.arma_di(a, "satchel")
	if not sc.is_empty() and sc.preparata:
		_b("Lancia la carica", func(): _imposta_modo(a, "satchel"), "Solo in piedi, fino a 3 esagoni.", a.postura == "standing")
	var nemici_qui: Array = p.unita_in(a.hex, "de")
	if not nemici_qui.is_empty():
		_gruppo("ASSALTO")
	for g in nemici_qui:
		_b("Assalta %s per uccidere" % g.lettera, func(): _esito(p.assalta(a.id, g.id, "uccidi")), "Bisogna essere in piedi.")
		_b("Assalta %s per catturare" % g.lettera, func(): _esito(p.assalta(a.id, g.id, "cattura")), "Bisogna essere in piedi.")
	if a.comandante and not a.panico:
		_gruppo("COMANDO")
		_b("Cedi il turno", func(): _imposta_modo(a, "cedi"), "Dai un turno a un soldato entro 2 esagoni (non ferito).")
		_b("Allerta un soldato", func(): _imposta_modo(a, "sveglia"), "Rendi consapevole un soldato entro 2 esagoni.")
	_azioni_equipaggiamento(a)
	_gruppo("FINE")
	_b("Passa il turno", func(): _esito(p.passa(a.id)))

## Salire e scendere da un veicolo americano nello stesso esagono.
## Missione 3: ponti (paragrafo 1000), deposito di carburante, ruota della jeep.
func _bottoni_ponte(a: Dictionary) -> void:
	if p.sherman_entrabile():
		_b("Fai entrare lo Sherman in A6", func(): _esito(p.entra_sherman()), "Lo comandi come un soldato (Z): guida fino a 3 PM piano o 6 veloce, cannone e mitragliatrice.")
	if a.hex in p.s.get("blocchi", []) and p.s.fase == "operazioni":
		_b("Sposta il blocco stradale", func(): _esito(p.sgombra_blocco(a.id)), "Servono almeno tre soldati attivi nell’esagono; costa un controllo Evento.")
	if bool(p.regola("eventi_continui", false)) and p.s.fase == "operazioni" and p.tedeschi_attivi().is_empty():
		_b("Aspetta i tedeschi", func(): _esito(p.aspetta_tedeschi()), "Si tirano eventi casuali finché un tedesco entra in gioco.")
	for par_s in p.s.get("scelte", {}):
		var ps: String = par_s
		_b(str(p.s.scelte[par_s]), func(): _esito(p.esegui_scelta(ps)), "Quando vuoi: si legge il paragrafo %s." % par_s)
	if int(a.get("paracadute", 0)) > 0 and p.s.fase == "round":
		_b("Togli il paracadute (%d)" % int(a.paracadute), func(): _esito(p.togli_paracadute(a.id)), "Due azioni, da accovacciati o in piedi: finché non l’ha tolto non può fare altro.", a.postura != "prone")
	var cassa: Dictionary = p.s.get("cassa", {})
	if not cassa.is_empty() and cassa.stato == "chiusa" and cassa.hex == a.hex:
		_b("Apri la cassa delle armi", func(): _esito(p.apri_cassa(a.id)), "Un’azione da accovacciati; poi il contenuto si prende con «Equipaggiamento».", a.postura == "crouching")
	for hi in p.installazioni_vicine(a):
		var hh2: String = hi
		var nome_i: String = {"antenna": "l’antenna", "radar": "la stazione radar", "rampa": "la rampa", "v2": "il V-2"}.get(str(p.s.installazioni[hi].nome), "l’installazione")
		if p.s.fase == "operazioni":
			_b("Fai saltare %s (%s)" % [nome_i, hi], func(): _esito(p.demolisci(a.id, hh2)), "Nelle Operazioni la carica si piazza a mano; nei Round va lanciata nell’esagono.")
	if int(a.get("documenti", 0)) > 0:
		_b("Porta i documenti fuori mappa", Callable(), "Valgono %d PV quando questo soldato esce dalla mappa." % int(a.documenti), false)
	if p.ss.m20.puo_sgombrare(a):
		_b("Sgombra il blocco stradale", func(): _esito(p.azione_ss(a.id, "sgombra")), "Nelle Operazioni costa due controlli Evento; nei Round servono 3 azioni (anche di soldati diversi). +1 PV.")
	for c in p.ss.m20.trasferibili(a):
		var arg_t: String = "%s>%s" % [c[0].id, c[1].id]
		_b("Sposta il carico da %s a %s" % [str(c[0].nome), str(c[1].nome)], func(): _esito(p.azione_ss(a.id, "trasferisci", arg_t)), "Nelle Operazioni costa due controlli Evento; nei Round 4 azioni (anche divise).")
	if p.ss.m20.attiva() and not p.arma_di(a, "bazooka").is_empty():
		for hb in p.s.get("blocchi", []):
			var hbs: String = hb
			if E.distanza(a.hex, hbs) <= 6 and p.terreno.vede(a.hex, hbs, a.postura, "standing"):
				_b("Bazooka sul blocco in %s" % hbs, func(): _esito(p.azione_ss(a.id, "bazooka_blocco", hbs)), "+2 per colpire; solo una penetrazione pesante lo sgombra.")
	if p.ss.m24.puo_scaricare(a):
		_b("Scarica i muli dalla chiatta", func(): _esito(p.azione_ss(a.id, "scarica_mulo", "")), "In K8 non stanno più di 4 muli: quando qualcuno se ne va si scaricano gli altri.")
	for vt in p.ss.m20.camion_da_trainare(a):
		var vid_t: String = vt.id
		if not vt.get("agganciato", false):
			_b("Aggancia il cavo al %s" % str(vt.nome).to_lower(), func(): _esito(p.azione_ss(a.id, "aggancia", vid_t)), "Un’azione: poi l’autista di un camion nell’esagono accanto può tirarlo fuori dal blocco.")
	for vt in p.ss.m20.puo_trainare(a):
		var vid_tr: String = vt.id
		_b("Traina il %s" % str(vt.nome).to_lower(), func(): _esito(p.azione_ss(a.id, "traina", vid_tr)), "Un’azione: il camion fuori uso viene tirato nel tuo esagono e il blocco si libera per un altro tentativo.")
	for w in p.ss.puo_impermeabilizzare(a):
		var tw: String = w.tipo
		var nome_w: String = T.ARMI[tw].breve
		if w.get("impermeabile", false):
			_b("Togli la protezione (%s)" % nome_w, func(): _esito(p.azione_ss(a.id, "impermeabilizza", tw)), "Un’azione. Sparare con l’arma ancora protetta la fa incepparsi con 25 o meno.")
		elif w.get("jam25", false):
			_b("Pulisci l’arma (%s)" % nome_w, func(): _esito(p.azione_ss(a.id, "pulisci", tw)), "Un’azione: l’arma bagnata torna a incepparsi solo col numero normale.")
		else:
			_b("Impermeabilizza (%s)" % nome_w, func(): _esito(p.azione_ss(a.id, "impermeabilizza", tw)), "Un’azione. Un’arma portata sott’acqua senza protezione si inceppa con 25 o meno finché non la si pulisce.")
	if p.ss.m24.puo_prendere(a):
		_b("Prendi i muli", func(): _esito(p.azione_ss(a.id, "prendi_muli")), "Si prende la corda di uno o due muli incustoditi nello stesso esagono: poi seguono il soldato. Chi guida i muli spara solo di rapido.")
	if p.ss.m24.puo_lasciare(a):
		_b("Lascia i muli (%d)" % p.ss.m24.muli_di(a).size(), func(): _esito(p.azione_ss(a.id, "lascia_muli")), "I muli restano qui, incustoditi: possono imbizzarrirsi o essere presi dai tedeschi.")
	if p.ss.m22.puo_scendere(a):
		_b("Scendi sotto il ponte", func(): _esito(p.azione_ss(a.id, "sotto_ponte")), "Un’azione: si scende fra i sostegni (accovacciati), dove si cercano e si disinnescano gli esplosivi. Lì si è difficili da colpire.")
	if p.ss.m22.puo_risalire(a):
		_b("Risali sul ponte", func(): _esito(p.azione_ss(a.id, "risali_ponte")), "Un’azione, con il cambio di postura gratuito.")
	if p.ss.m22.puo_disinnescare(a):
		_b("Disinnesca l’esplosivo", func(): _esito(p.azione_ss(a.id, "disinnesca")), "Due azioni in tutto (anche di soldati diversi): con la prima il segnalino passa sul lato 1, con la seconda è disinnescato (+1 PV).")
	if p.ss.m21.puo_salire_pb(a):
		_b("Sali sulla motovedetta", func(): _esito(p.azione_ss(a.id, "motovedetta")), "Un’azione, dallo stesso esagono o da uno adiacente. Quando tutta la squadra è a bordo la motovedetta riparte.")
	if p.ss.puo_esplosivo(a):
		_b("Applica l’esplosivo a tempo alla chiatta", func(): _esito(p.azione_ss(a.id, "esplosivo")), "Un’azione. Salta alla fine del Round successivo (nelle Operazioni dopo due spostamenti); ratés 05. Chiatta distrutta: 3 PV.")
	if p.ss.puo_salire_chiatta(a):
		_b("Sali sulla chiatta", func(): _esito(p.azione_ss(a.id, "chiatta")), "Dall’acqua costa un’azione; a bordo si è in copertura.")
	for vb in p.ss.chiatte_per_bazooka(a):
		var vid: String = vb.id
		_b("Bazooka sulla %s (%s)" % [str(vb.nome).to_lower(), vb.hex], func(): _esito(p.azione_ss(a.id, "bazooka_chiatta", vid)), "Bersaglio grande allo scoperto: con una penetrazione media o pesante la chiatta salta (3 PV).")
	if p.ph.attiva() and p.ph.nel_deposito_navale(a):
		_b("Prendi esplosivi al plastico", func(): _esito(p.azione_ph(a.id, "prendi")), "Due cariche a testa; ogni carica occupa una casella di porto.")
	if p.ph.attiva() and int(a.get("esplosivi_ph", 0)) > 0:
		_b("Piazza esplosivo al plastico (%d)" % int(a.esplosivi_ph), func(): _esito(p.azione_ph(a.id, "piazza")), "Nei Round salta all’inizio del secondo Round; nelle Operazioni quando la squadra si è allontanata. Edificio distrutto: 2 PV.")
	if p.ph.attiva() and a.hex in ["W12", "X12"] and p.s.get("ph", {}).get("magazzino", false):
		_b("Fai saltare il cannone costiero", func(): _esito(p.azione_ph(a.id, "cannone")), "Serve una carica da demolizione; il cannone distrutto vale 4 PV.")
	if p.ph.puo_aprire_chiuse(a):
		var fatte: int = int(p.s.ph.chiuse.get("azioni", 0))
		_b("Apri le chiuse della diga (%d/4)" % fatte if p.fase_round() else "Apri le chiuse della diga", func(): _esito(p.azione_ph(a.id, "chiuse")), "Nei Round servono quattro azioni, anche di soldati diversi; nelle Operazioni costa un controllo degli eventi casuali.")
	if p.ph.attiva() and p.ph.esplosivo(a.hex) > 0:
		_b("Disinnesca l’esplosivo (%d/2)" % (2 - p.ph.esplosivo(a.hex)), func(): _esito(p.disinnesca_esplosivo(a.id)), "Due azioni in tutto, anche di soldati diversi; ogni esplosivo disinnescato vale 2 PV.")
	if bool(p.regola("disinnesco", false)) and p.ponti().has(a.hex) and p.ponte_intatto(a.hex) and not p.ponte_stato(a.hex).get("catturato", false):
		_b("Stacca le cariche del ponte (%d/4)" % int(p.ponte_stato(a.hex).get("disinnesco", 0)), func(): _esito(p.disinnesca_ponte(a.id)), "Quattro turni in tutto, anche di soldati diversi; nelle Operazioni costa un controllo Evento.")
	for x in p.azioni_ponte(a):
		var az: String = x.azione
		var hh: String = x.hex
		var aiuto: String = {"tanica": "Occupa una casella di porto. Attraversa il ponte di legno con la tanica per poterlo incendiare.",
			"carica": "Serve una carica preparata. Il ponte di pietra ne vuole due, quello di legno una.",
			"brilla": "Le cariche esplodono subito: chi è sul ponte muore.",
			"fuoco": "Il ponte di legno brucia per il resto della missione.",
			"bazooka": "Serve una penetrazione pesante; modificatore +4, si ignora il terreno."}.get(az, "")
		_b(str(x.testo), func(): _esito(p.azione_ponte(a.id, az, hh)), aiuto)
	if p.ruota_da_cambiare(a):
		_b("Cambia la ruota della jeep", func(): _esito(p.cambia_ruota(a.id)), "Nelle Operazioni due controlli Evento; nei Round 10 azioni in tutto.")

func _bottoni_veicolo(a: Dictionary) -> void:
	var veic: Dictionary = p.veicoli.di(a)
	if p.veicoli.e_canoa(veic) and not p.veicoli.spiaggiata(veic):
		return
	if a.get("carro_us", false):
		return
	if a.get("autista_camion", false) and not veic.is_empty():
		if p.ph.puo_caricare(a):
			_b("Carica il carburante (%d/4)" % int(veic.get("azioni_carico", 0)), func(): _esito(p.carica_camion(a.id)), "Quattro azioni in U14 (nelle Operazioni basta un controllo degli eventi casuali).")
		if a.hex == "A3":
			_b("Esci da A3 con il camion", func(): _esito(p.esci(a.id)), "Carico di carburante vale 2 PV; poi arriva il camion successivo.")
		return
	if not veic.is_empty():
		_b("Scendi dalla %s" % veic.nome, func(): _esito(p.scendi_veicolo(a.id)), "Nei Round costa 1 punto movimento di un’azione di movimento.")
		return
	for v in p.veicoli.in_esagono(a.hex):
		if p.veicoli.attivo(v) and v.lato == "us":
			_b("Sali sulla %s" % v.nome, func(): _esito(p.sali_veicolo(a.id)), "Il primo a bordo guida; gli altri sono passeggeri e possono usare la mitragliatrice. Nei Round costa 1 punto movimento.")
			return

## Armi con cui il soldato ha almeno un tedesco da colpire (mirato o rapido).
func _armi_con_bersagli(a: Dictionary, armi: Array, mirato: bool) -> Array:
	if a.hex == "":
		return []
	var nemici: Array = p.tedeschi_attivi().filter(func(g): return p.in_mappa(g))
	# Da prono si guarda cosa vedrebbe alzandosi (il cambio di postura viene prima del tiro).
	var prono: bool = a.postura == "prone" and not p.ss.sott_acqua(a)
	if prono:
		a.postura = "crouching"
	var out: Array = armi.filter(func(w):
		for g in nemici:
			if p.probabilita_tiro(a, w, g, mirato).ok:
				return true
		return false)
	if prono:
		a.postura = "prone"
	return out

func _bottoni_fuoco(a: Dictionary, mirato: bool) -> void:
	var armi: Array = p.armi_da_fuoco(a)
	if not mirato:
		armi = armi.filter(func(x): return x.tipo != "bazooka")
	_gruppo("FUOCO")
	if armi.is_empty():
		_b("Nessuna arma pronta", Callable(), "Arma inceppata, scarica o non preparata.", false)
		return
	# Senza bersagli non si propone il tiro ai tedeschi (restano bunker e faro, che sono bersagli fissi).
	var con_bersagli: Array = _armi_con_bersagli(a, armi, mirato)
	var fissi: bool = mirato and (not p.bunker_in_vista(a).is_empty() or (p.ph.faro_hex() != "" and a.hex != "" and p.terreno.vede(a.hex, p.ph.faro_hex(), a.postura, "standing")))
	if con_bersagli.is_empty() and not fissi:
		_b("Nessun bersaglio in vista", Callable(), "Nessun tedesco visibile e a tiro con le armi pronte: il tiro non serve.", false)
		return
	if not con_bersagli.is_empty():
		armi = con_bersagli
	if not armi_scelta_valida(a, armi):
		arma_scelta[a.id] = armi[0].tipo
	if armi.size() > 1:
		for arma in armi:
			var scelta: bool = arma_scelta[a.id] == arma.tipo
			var b := _b(("Arma: " if scelta else "Usa: ") + str(T.ARMI[arma.tipo].breve), func(): arma_scelta[a.id] = arma.tipo; _aggiorna_tutto(), "Arma da usare")
			if scelta:
				b.add_theme_color_override("font_color", Tema.OTTONE)
	if mirato:
		for hb in p.bunker_in_vista(a):
			var hbb: String = hb
			if p.s.bunker[hb].get("fortificato", false):
				_b("Spara all’edificio fortificato in %s" % hb, func(): _esito(p.tiro_bunker(a.id, arma_scelta[a.id], hbb)), "Tiro mirato con +4 (muro): poi la tabella dei colpi (muro, apertura, porta, equipaggio). Distrutto: +2 PV.", a.postura != "prone")
			else:
				_b("Spara al bunker in %s" % hb, func(): _esito(p.tiro_bunker(a.id, arma_scelta[a.id], hbb)), "Tiro mirato con +2: poi la tabella dei colpi (muro, feritoia, porta, equipaggio).", a.postura != "prone")
		var hf: String = p.ph.faro_hex()
		if hf != "" and a.hex != "" and p.terreno.vede(a.hex, hf, a.postura, "standing"):
			_b("Spara al faro in %s" % hf, func(): _esito(p.tiro_faro(a.id, arma_scelta[a.id])), "Tiro mirato con +1: con penetrazione leggera o migliore il faro si spegne.", a.postura != "prone")
		if not con_bersagli.is_empty():
			var b := _b("Tiro mirato", func(): _imposta_modo(a, "mirato"), "Un tiro senza malus; il bazooka spara solo mirato.", a.postura != "prone")
			if modo == "mirato":
				b.add_theme_color_override("font_color", Tema.OTTONE)
	elif modo != "rapido" and not con_bersagli.is_empty():
		_b("Tiro rapido", func(): _imposta_modo(a, "rapido"))

func armi_scelta_valida(a: Dictionary, armi: Array) -> bool:
	if not arma_scelta.has(a.id):
		return false
	for x in armi:
		if x.tipo == arma_scelta[a.id]:
			return true
	return false

func _annulla_carica(a: Dictionary) -> void:
	if p.s.turno.is_empty() or str(p.s.turno.get("id", "")) != a.id:
		_aggiorna_tutto()
		return
	p.s.turno.azione = "muovi"
	_esito(p.fine_azione(a.id))

func _azioni_missione() -> void:
	# Scale del campanile (S13, mappa B): si sale e si scende.
	if not selezione.is_empty() and p.s.fase in ["operazioni", "round"]:
		var ap: Dictionary = p.u(selezione[0])
		if not ap.is_empty() and p.puo_agire(ap) == "" and p.terreno.ha_piani(str(ap.hex)) and not p.veicoli.attivo(p.veicoli.di(ap)):
			_gruppo("SCALE")
			var su: bool = p.piano(ap) == 0
			_b("Sali al piano superiore" if su else "Scendi al pianterreno", func(): _esito(p.cambia_piano(ap.id)),
				"Nei Round costa 1 punto movimento e bisogna essere in piedi; nelle Operazioni è libero. Dal piano superiore si vede più lontano; tra i due piani non ci si vede e non ci si spara, ma una granata si può lanciare su o giù.")
	# Missione 12: galleria e compagni da slegare.
	if not selezione.is_empty() and p.mo.attiva() and p.s.fase in ["operazioni", "round"]:
		var a: Dictionary = p.u(selezione[0])
		if not a.is_empty() and p.puo_agire(a) == "":
			var legati: Array = p.mo.legati_qui(a)
			var galleria_si: bool = p.mo.puo_entrare_galleria(a)
			var galleria_no: bool = p.mo.puo_uscire_galleria(a)
			if not legati.is_empty() or galleria_si or galleria_no:
				_gruppo("MISSIONE")
			for x in legati:
				if x.id != a.id:
					_b("Slega %s" % x.lettera, func(): _esito(p.mo.slega(a.id, x.id)), "Nei Round costa un’azione; chi viene slegato riceve un turno.")
			if galleria_si:
				_b("Entra nella galleria", func(): _esito(p.mo.galleria(a.id, true)), "Sotto il ponte: in galleria i tedeschi non ti vedono e si leggono solo i paragrafi T.")
			if galleria_no:
				_b("Sali dalla botola" if a.hex != p.mo.ingresso_galleria() else "Esci dalla galleria", func(): _esito(p.mo.galleria(a.id, false)))
	_azioni_missione_18()
	_azioni_berserk()
	if p.s.fase == "operazioni" and p.condizioni_vittoria().ok:
		_gruppo("MISSIONE")
		var b := _b("Missione compiuta: termina", func(): _conferma("Terminare la missione?", str(p.missione.get("testo_fine", "Tutti gli obiettivi sono raggiunti: ottieni 4 PV supplementari. I soldati incapacitati negli edifici non fanno perdere punti.")), func(): _esito(p.termina_missione("obiettivo"))))
		b.add_theme_color_override("font_color", Tema.OTTONE)

## 689: placcare il compagno fuori di testa nello stesso esagono. 718: portare la scialuppa in quattro.
func _azioni_berserk() -> void:
	if selezione.is_empty() or not (p.s.fase in ["operazioni", "round"]):
		return
	var a: Dictionary = p.u(selezione[0])
	if a.is_empty() or p.puo_agire(a) != "" or a.hex == "":
		return
	var port: Array = p.portatori_scialuppa(a)
	if not port.is_empty() and a.postura == "standing":
		_gruppo("SCIALUPPA")
		_b("Porta la scialuppa (con %s)" % ", ".join(port.filter(func(x): return x.id != a.id).map(func(x): return x.lettera)),
			func(): modo = "scialuppa"; _aggiorna_tutto(), "Quattro uomini in piedi la portano insieme fino a una spiaggia o una banchina, dove si vara.")
	for b in p.unita_in(a.hex, "us"):
		if b.get("berserk", false) and b.id != a.id:
			var bid: String = b.id
			_gruppo("FUORI DI TESTA")
			_b("Placca %s" % b.lettera, func(): _esito(p.placca(a.id, bid)), "Dado 0–7: placcato; poi 3–9 torna in sé e tutti e due cadono proni.")

## Missione 18: ingresso degli Sherman di rinforzo, Jagdpanther da servire.
func _azioni_missione_18() -> void:
	if not p.ph.m18.attiva() or not (p.s.fase in ["operazioni", "round"]):
		return
	var da_piazzare: Array = p.ph.m18.sherman_da_piazzare()
	if not da_piazzare.is_empty():
		_gruppo("SHERMAN")
		for id in da_piazzare:
			var sid: String = id
			_b("Sherman %s: entra da %s (cambia)" % [sid, str(p.u(sid).get("ingresso_18", "K19"))], func(): p.ph.m18.cambia_ingresso(sid); _aggiorna_tutto(),
				"Gli Sherman entrano da soli al loro primo turno, accanto a B19, F19, K19, N19 o R19: scegli tu dove.")
	if selezione.is_empty():
		return
	var a: Dictionary = p.u(selezione[0])
	if a.is_empty() or p.puo_agire(a) != "":
		return
	var j: Dictionary = p.ph.m18.jagd()
	if j.is_empty() or a.hex != str(j.hex):
		return
	_gruppo("JAGDPANTHER")
	if p.ph.m18.puo_salire_jagd(a):
		_b("Sali sul Jagdpanther (%d/2)" % j.equipaggio.size(), func(): _esito(p.jagd_sali(a.id)), "Con due soldati a bordo si usano il cannone (4 colpi) e la mitragliatrice di scafo, verso est, con abilità −1. Il Jagdpanther non è mai un bersaglio.")
	elif a.get("in_jagd", false):
		var can: Dictionary = {}
		for w in a.armi:
			if w.get("jagd", false) and w.tipo == "cannone":
				can = w
		if not can.is_empty() and not can.preparata and int(a.munizioni.get("cannone", 0)) > 0:
			_b("Carica il cannone (%d colpi)" % int(a.munizioni.get("cannone", 0)), func(): _esito(p.prepara(a.id, "cannone")), "Un’azione: poi il cannone spara una volta.")
		_b("Scendi dal Jagdpanther", func(): _esito(p.jagd_scendi(a.id)))

func _imposta_modo(a: Dictionary, m: String) -> void:
	modo = m if modo != m else ""
	_ultimo_esito = ""
	if m in ["mirato", "rapido"] and not arma_scelta.has(a.id):
		var armi := p.armi_da_fuoco(a)
		if not armi.is_empty():
			arma_scelta[a.id] = armi[0].tipo
	_aggiorna_tutto()
	if modo != "":
		var testi := {"mirato": "TIRO MIRATO: tocca un tedesco evidenziato in rosso. Accanto a ogni bersaglio c’è la probabilità di colpirlo.",
			"rapido": "TIRO RAPIDO: tocca un tedesco evidenziato in rosso. Accanto a ogni bersaglio c’è la probabilità di colpirlo.",
			"granata": "GRANATA: tocca l’esagono bersaglio (arancione).", "satchel": "CARICA: tocca l’esagono bersaglio (arancione).",
			"cedi": "CEDI IL TURNO: tocca un compagno entro 2 esagoni (azzurro).", "sveglia": "ALLERTA: tocca un compagno inconsapevole entro 2 esagoni (azzurro).",
			"trascina": "TRASCINA: tocca l’esagono adiacente in cui trascinare (verde).",
			"scialuppa": "SCIALUPPA: tocca l’esagono di terra adiacente in cui portarla (verde); nei Round fino a 2 esagoni."}
		aiuto_azioni.text = testi.get(modo, "")
		aiuto_azioni.add_theme_color_override("font_color", Color("f2d98c"))
		_tut_modo(modo)
		if modo in ["mirato", "rapido"] and mappa.etichette.is_empty():
			aiuto_azioni.text += " Nessun bersaglio in vista con quest’arma."
		_gruppo_box = null
		var b := _b("Annulla", func(): modo = ""; _aggiorna_tutto(), "Esc")
		b.custom_minimum_size = Vector2(0, 48)
		flusso_azioni.move_child(b, 0)

## Turno dei mortai (Missione 10): due colpi, ognuno su un esagono toccato.
func _azioni_mortai(a: Dictionary) -> void:
	var usati: Array = p.s.turno.get("colpi", []) if not p.s.turno.is_empty() and p.s.turno.id == a.id else []
	var marc: Array = p.s.get("art_marcatori", ["", ""])
	aiuto_azioni.text = "Scegli un colpo e tocca l’esagono bersaglio. Un colpo nuovo si disperde molto; entro due esagoni dal " \
		+ "colpo precedente si sposta con poca dispersione; sullo stesso esagono mantiene il tiro senza dispersione."
	_gruppo("MORTAI")
	for k in 2:
		if k in usati:
			continue
		var dove := " (ora in %s)" % marc[k] if str(marc[k]) != "" else ""
		_b("Colpo %d%s" % [k + 1, dove], func(): modo = "mortaio%d" % k; _aggiorna_tutto(), "Poi tocca l’esagono bersaglio.")
	_gruppo("FINE")
	_b("Fine del fuoco", func(): _esito(p.passa(a.id)))

# =================================================================== mappa: clic e passaggio
func _clic_mappa(h: String, _tasto: int) -> void:
	if riproducendo or p.s.pausa != "" or p.s.fase == "fine" or finestra.visible:
		return
	if p.s.fase == "schieramento":
		if h in p.esagoni_ingresso() and not selezione.is_empty():
			p.schiera(selezione, h)
			# pronto il prossimo soldato ancora fuori
			var fuori: Array = p.americani().filter(func(x): return x.stato == "fuori" and not x.get("carro_us", false))
			if not fuori.is_empty():
				selezione = [fuori[0].id]
			_salva()
		else:
			var qui: Array = p.unita_in(h, "us")
			if not qui.is_empty():
				selezione = qui.map(func(x): return x.id)
		_aggiorna_tutto()
		return
	var a: Dictionary = p.u(selezione[0]) if not selezione.is_empty() else {}
	if not a.is_empty():
		match modo:
			"mirato", "rapido":
				var bersagli: Array = []
				var arma := p.arma_di(a, arma_scelta.get(a.id, ""))
				for g in p.unita_in(h, "de"):
					if not arma.is_empty() and p.probabilita_tiro(a, arma, g, modo == "mirato").ok:
						bersagli.append(g)
				if bersagli.size() == 1:
					_spara(a, bersagli[0])
				elif bersagli.size() > 1:
					_menu_bersagli(a, bersagli)
				return
			"granata", "satchel":
				_esito(p.lancia(a.id, modo, h))
				return
			"mortaio0", "mortaio1":
				var k := 0 if modo == "mortaio0" else 1
				modo = ""
				_esito(p.mo.colpo(a.id, k, h))
				return
			"scialuppa":
				_esito(p.porta_scialuppa(a.id, h))
				return
			"trascina":
				var f: Array = p.unita_in(a.hex, "us", false).filter(func(x): return x.stato in ["incapacitato", "morto"])
				if not f.is_empty():
					_esito(p.trascina(a.id, f[0].id, h))
				return
			"cedi", "sveglia":
				for x in p.unita_in(h, "us"):
					if x.id != a.id:
						_esito(p.cedi_turno(a.id, x.id) if modo == "cedi" else p.sveglia(a.id, x.id))
						return
				return
		if h in mappa.evidenzia and _puo_muovere(a):
			_esito(p.muovi(selezione.duplicate(), h))
			return
	# Selezione dei soldati sulla mappa
	var miei: Array = p.unita_in(h, "us")
	if p.fase_round():
		var di_turno: Array = p.americani_di_turno().map(func(x): return x.id)
		miei = miei.filter(func(x): return x.id in di_turno)
	if not miei.is_empty():
		if _ultimo_click == h:
			_indice_click = (_indice_click + 1) % miei.size()
		else:
			_indice_click = 0
		_ultimo_click = h
		selezione = [miei[_indice_click].id]
		modo = ""
		_aggiorna_tutto()

func _spara(a: Dictionary, g: Dictionary) -> void:
	var r := p.tiro(a.id, arma_scelta.get(a.id, ""), g.id, modo == "mirato")
	if p.s.turno.is_empty() or p.s.turno.get("azione", "") != "rapido":
		modo = ""
	_esito(r)

func _menu_bersagli(a: Dictionary, lista: Array) -> void:
	menu_bersagli.clear()
	_bersagli_menu = lista
	var arma := p.arma_di(a, arma_scelta.get(a.id, ""))
	for i in lista.size():
		var g: Dictionary = lista[i]
		var pr := p.probabilita_tiro(a, arma, g, modo == "mirato")
		menu_bersagli.add_item("%s · %s · %d%%" % [p.nome(g), T.NOMI_POSTURA[g.postura], (int(pr.prob) + 1) * 10], i)
	menu_bersagli.position = Vector2i(get_global_mouse_position())
	menu_bersagli.popup()

func _scelto_bersaglio(i: int) -> void:
	if selezione.is_empty() or i >= _bersagli_menu.size():
		return
	_spara(p.u(selezione[0]), _bersagli_menu[i])

func _sopra_mappa(h: String) -> void:
	var pannello: Control = info_hex.get_meta("pannello")
	if h == "":
		pannello.visible = false
		return
	var t := p.terreno
	var righe: Array = ["%s · %s · quota %d" % [h, t.nome_tipo(h), t.quota(h)]]
	var extra: Array = []
	if p.s.eventi.has(h):
		extra.append("segnalino Evento")
	if p.s.mine.has(h):
		extra.append("CAMPO MINATO")
	if p.numero == 1 and h in ["T8", "K13", "L13"]:
		extra.append("obiettivo: edificio")
	if p.numero == 1 and h in p.alture_obiettivo():
		extra.append("obiettivo: altura")
	if p.numero != 1 and h in p.obiettivi_mappa():
		extra.append("obiettivo")
	if not extra.is_empty():
		righe.append(", ".join(extra))
	for x in p.unita_in(h, "", false):
		var st: String = T.NOMI_POSTURA.get(x.postura, x.postura)
		if x.stato != "attivo":
			st = x.stato
		righe.append("· %s — %s%s" % [p.nome(x), st, ", ferito" if x.ferito and x.stato == "attivo" else ""])
	for o in p.s.oggetti.get(h, []):
		righe.append("· a terra: " + T.ARMI.get(o.tipo, {}).get("nome", o.tipo))
	if not selezione.is_empty() and mappa.evidenzia.has(h) and modo == "" and not riproducendo and (p.s.fase == "schieramento" or _puo_muovere(p.u(selezione[0]))):
		var chi: String = ", ".join(selezione.map(func(id): return p.u(id).lettera))
		righe.append("Qui %s %s" % [chi, "resta IN COMANDO" if p.in_comando_se(selezione, h) else "sarebbe FUORI COMANDO: rischia il panico con i numeri rossi"])
	if not selezione.is_empty():
		var a := p.u(selezione[0])
		if a.hex != "" and a.hex != h:
			var v := t.vista(a.hex, h, a.postura, "standing")
			righe.append("Vista da %s: %s" % [a.lettera, "libera" if v.ok else "bloccata (" + str(v.motivo) + ")"])
			if modo in ["mirato", "rapido"]:
				var arma := p.arma_di(a, arma_scelta.get(a.id, ""))
				for g in p.unita_in(h, "de"):
					if not arma.is_empty():
						righe.append("%s: %s" % [g.lettera, p.testo_probabilita(p.probabilita_tiro(a, arma, g, modo == "mirato"))])
			elif modo in ["granata", "satchel"]:
				var pl := p.probabilita_lancio(a, modo, h)
				righe.append(p.testo_probabilita(pl) if pl.ok else "Lancio impossibile: " + str(pl.motivo))
			elif modo == "" and _puo_muovere(a) and h in mappa.evidenzia and p.fase_round():
				var c: int = t.costo_movimento(a.hex, h) if a.hex != "" else 1
				righe.append("Costo: %d PM%s" % [c, " (strisciando: tutto il movimento)" if a.postura == "crouching" else ""])
	info_hex.text = "\n".join(righe)
	pannello.visible = true
	pannello.reset_size()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if tutorial != null and tutorial.aperto() and not finestra.visible and ev.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			tutorial.tasto(ev.keycode == KEY_ESCAPE)
			get_viewport().set_input_as_handled()
			return
		if ev.keycode == KEY_ESCAPE:
			if finestra.visible:
				_chiudi_finestra()
			elif riproducendo:
				_salta_tutto = true
				_avanti = true
			elif modo != "":
				modo = ""
				_aggiorna_tutto()
		elif ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			if finestra.visible:
				return
			if riproducendo:
				_premi_continua()
			elif p.s.pausa != "":
				_prosegui()

# =================================================================== esiti e riproduzione a passi
func _esito(r: Dictionary) -> void:
	if riproducendo:
		return
	if not r.get("ok", false):
		aiuto_azioni.text = "NON SI PUÒ: " + str(r.get("errore", "Azione non valida."))
		aiuto_azioni.add_theme_color_override("font_color", Color("f2a58f"))
		return
	if not (modo == "rapido" and not p.s.turno.is_empty() and p.s.turno.get("azione", "") == "rapido"):
		modo = ""
	_ultimo_esito = ""
	_attori_comando = selezione.duplicate()
	mappa.pulisci_tracce()
	_salva()
	_riproduci()

func _prosegui() -> void:
	if riproducendo:
		return
	_attori_comando = []
	p.prosegui()
	_salva()
	_riproduci()

func _premi_continua() -> void:
	if _in_attesa:
		_avanti = true
	else:
		_salta_passo = true

func _cambia_modo() -> void:
	automatico = not automatico
	_salva_preferenze()
	_aggiorna_bottoni_scheda()
	if automatico and _in_attesa:
		_avanti = true

func _cambia_velocita() -> void:
	mappa.velocita = 2.5 if mappa.velocita < 1.5 else 1.0
	_salva_preferenze()
	_aggiorna_bottoni_scheda()

func _aggiorna_bottoni_scheda() -> void:
	if sch_modo == null:
		return
	sch_modo.text = "Modo: automatico" if automatico else "Modo: passo passo"
	sch_velocita.text = "Velocità: doppia" if (mappa != null and mappa.velocita > 1.5) else "Velocità: normale"
	if _in_attesa:
		sch_continua.text = "Continua"
		sch_continua.add_theme_color_override("font_color", Color("fff3c4"))
		sch_continua.add_theme_stylebox_override("normal", Tema.scatola(Color("6b5a22"), Tema.OTTONE, 2, 3, 10))
	else:
		sch_continua.text = "Mostra subito"
		sch_continua.remove_theme_color_override("font_color")
		sch_continua.remove_theme_stylebox_override("normal")

## Sorveglianza della riproduzione: se la sequenza si interrompe a metà (un errore imprevisto),
## l’interfaccia non resta bloccata: si ripristina da sola e dice in che punto è successo.
var _battito := 0
var _gen := 0
var _punto := ""

func _process(delta: float) -> void:
	var ora := Time.get_ticks_msec()
	if delta > 1.0 or not riproducendo:
		_battito = ora
	elif ora - _battito > 4000:
		_ripristina()

func _ripristina() -> void:
	_gen += 1
	var dove := _punto
	riproducendo = false
	_in_attesa = false
	stato_vis = {}
	_mostrate = _lotto
	mappa.animazioni.clear()
	mappa.mobili.clear()
	mappa.fine_riproduzione()
	mappa.linee = []
	_aggiorna_bottoni_scheda()
	_aggiorna_tutto()
	_ultimo_esito = "La sequenza si era interrotta (%s): l’ho ripristinata, la partita continua da qui. Se ricapita, riferiscimi questo testo." % dove
	_aggiorna_azioni()
	push_warning("Riproduzione ripristinata: " + dove)

func _attendi(t: float) -> void:
	var fine := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < fine and not _salta_tutto and not _salta_passo:
		_battito = Time.get_ticks_msec()
		await get_tree().process_frame

func _attendi_clic() -> void:
	_in_attesa = true
	_avanti = false
	_aggiorna_bottoni_scheda()
	while not _avanti and not _salta_tutto and not automatico:
		_battito = Time.get_ticks_msec()
		await get_tree().process_frame
	_in_attesa = false
	_aggiorna_bottoni_scheda()

## Divide gli eventi di un comando in passi: l’azione del giocatore, poi ogni fase e ogni tedesco.
func _dividi(voci: Array, stato0: Dictionary, vista0: Dictionary) -> Array:
	var passi: Array = []
	var cor := {"tipo": "comando", "dati": {}, "voci": [], "stato": stato0, "vista": vista0}
	for v in voci:
		if v.t == "passo":
			if not cor.voci.is_empty() or cor.tipo != "comando":
				passi.append(cor)
			cor = {"tipo": str(v.tipo), "dati": v, "voci": [], "stato": v.stato, "vista": v.vista}
		else:
			cor.voci.append(v)
	if not cor.voci.is_empty() or cor.tipo != "comando":
		passi.append(cor)
	return passi

func _da_confermare(ps: Dictionary) -> bool:
	if ps.tipo != "comando":
		return true
	for v in ps.voci:
		if v.t in ["par", "errore", "danno"]:
			return true
	return false

func _durata_riga(v: Dictionary) -> float:
	var d := 0.3
	match str(v.t):
		"par":
			d = clampf(0.5 + str(v.x).length() / 400.0, 0.6, 1.4)
		"dado":
			d = 0.45
		"combattimento":
			d = 0.4
		"danno", "attivazione", "pv", "condizione":
			d = 0.5
		"azione", "tedesco", "round":
			d = 0.15
	return d / mappa.velocita

var _n_passo := 0

## Riproduce gli eventi dell’ultimo comando, un passo alla volta.
func _riproduci(ripetizione := false) -> void:
	var voci: Array = p.recenti.duplicate()
	if not ripetizione:
		_ultima_sequenza = voci
		_ultima_vista = p.vista_iniziale
		_ultimo_stato = p.stato_iniziale
	var passi := _dividi(voci, _ultimo_stato, _ultima_vista)
	var banale := true
	for v in voci:
		if v.t in ["passo", "par", "dado", "danno", "combattimento", "attivazione", "condizione", "pv", "fine", "errore"] or (v.t == "fx" and v.fx != "postura"):
			banale = false
	_lotto = voci.filter(func(v): return v.t != "fx" and v.t != "passo").size()
	if banale or passi.is_empty():
		_mostrate = _lotto
		_aggiorna_tutto()
		_dopo_riproduzione(ripetizione)
		return
	riproducendo = true
	_gen += 1
	var gen := _gen
	_battito = Time.get_ticks_msec()
	_salta_tutto = false
	_mostrate = 0
	_titolo_lotto = "OPERAZIONI"
	var tiro_proprio := {}
	mappa.evidenzia = {}
	mappa.etichette = {}
	mappa.linee = []
	_aggiorna_azioni()
	for i in passi.size():
		if gen != _gen:
			return
		var ps: Dictionary = passi[i]
		_punto = "passo %d di %d, %s" % [i + 1, passi.size(), ps.tipo]
		_battito = Time.get_ticks_msec()
		_n_passo += 1
		_salta_passo = false
		mappa.passo_corrente = _n_passo
		stato_vis = ps.stato
		mappa.stato_pannelli = ps.stato
		mappa.vista = ps.vista
		mappa.attore_id = ""
		_chiave_fase = _chiave_passo(ps)
		_prepara_scheda(ps)
		if str(ps.tipo) == "tedesco":
			var gt: Dictionary = ps.stato.unita.get(str(ps.dati.id), {})
			_agente_centrato = ""
			mappa.centra_su(str(gt.get("hex", "")))
		_aggiorna_pannelli()
		_render_rapporto(true)
		if not ripetizione and not _salta_tutto and _tut_attivo() and tutorial.lezione(_tut_passo(ps)):
			await _attendi_lezione()
			if gen != _gen:
				return
		if not _salta_tutto and ps.tipo != "comando":
			await _attendi(0.35 / mappa.velocita)
		for v in ps.voci:
			if gen != _gen:
				return
			_battito = Time.get_ticks_msec()
			_punto = "passo %d di %d, %s, voce %s %s" % [i + 1, passi.size(), ps.tipo, v.t, v.get("fx", "")]
			if v.t == "fx":
				_scheda_fx(v)
				if v.fx == "tiro" and ps.tipo == "comando":
					tiro_proprio = v
				if _salta_tutto or _salta_passo:
					mappa.anima(v)
					continue
				var d: float = mappa.anima(v)
				if d > 0.0:
					await _attendi(d)
			else:
				_scheda_riga(v)
				_mostrate += 1
				_render_rapporto(true)
				if not ripetizione and not _salta_tutto and _tut_attivo():
					for id_lez in _tut_voce(v).split(",", false):
						if tutorial.lezione(id_lez):
							await _attendi_lezione()
							if gen != _gen:
								return
				if not _salta_tutto and not _salta_passo:
					await _attendi(_durata_riga(v))
		if gen != _gen:
			return
		_punto = "passo %d di %d, %s, chiusura" % [i + 1, passi.size(), ps.tipo]
		# Il passo è finito: i pannelli passano allo stato successivo, la scheda resta leggibile.
		var prossimo: Dictionary = passi[i + 1] if i + 1 < passi.size() else {}
		stato_vis = prossimo.get("stato", {})
		mappa.stato_pannelli = stato_vis
		mappa.vista = prossimo.vista if not prossimo.is_empty() else p.istantanea()
		mappa.animazioni.clear()
		mappa.mobili.clear()
		mappa.queue_redraw()
		_aggiorna_pannelli()
		_aggiorna_obiettivi()
		if _salta_tutto:
			continue
		if _da_confermare(ps):
			if automatico:
				_salta_passo = false
				var lunghezza := "\n".join(_perche_righe).length() + "\n".join(_esito_righe).length()
				await _attendi(clampf(1.2 + lunghezza / 110.0, 1.6, 7.0) / mappa.velocita)
			else:
				await _attendi_clic()
	if gen != _gen:
		return
	_punto = "fine sequenza"
	_mostrate = _lotto
	mappa.fine_riproduzione()
	mappa.linee = []
	riproducendo = false
	for v in _adattivi:
		v["alt"] = 0.0
	_agente_centrato = ""
	stato_vis = {}
	_ultimo_esito = _riassunto_tiro(tiro_proprio) if passi.size() == 1 and passi[0].tipo == "comando" else ""
	_aggiorna_tutto()
	_dopo_riproduzione(ripetizione)

func _dopo_riproduzione(ripetizione: bool) -> void:
	if p.s.fase == "fine":
		if not ripetizione:
			_mostra_fine()
	elif p.s.pausa != "" and not ripetizione:
		# La sequenza continua da sola: ogni passo ha già chiesto la sua conferma.
		_prosegui.call_deferred()

func _riassunto_tiro(fx: Dictionary) -> String:
	if fx.is_empty():
		return ""
	var chi := p.u(str(fx.tiratore))
	var su := p.u(str(fx.bersaglio))
	var esito := "ARMA INCEPPATA"
	if fx.esito == "colpito":
		esito = "COLPITO, " + str(fx.get("danno", ""))
	elif fx.esito == "mancato":
		esito = "MANCATO"
	var dadi := (" (serviva 0–%d, è uscito %d)" % [int(fx.prob), int(fx.dado)]) if fx.has("dado") else ""
	return "Ultimo tiro: %s contro %s: %s%s." % [chi.get("lettera", "?"), su.get("lettera", "?"), esito, dadi]

func _rivedi() -> void:
	if riproducendo or _ultima_sequenza.is_empty():
		return
	p.recenti = _ultima_sequenza.duplicate()
	mappa.pulisci_tracce()
	_riproduci(true)

## Fase da accendere nella barra durante un passo.
func _chiave_passo(ps: Dictionary) -> String:
	match str(ps.tipo):
		"consapevolezza", "evento", "iniziativa":
			return str(ps.tipo)
		"tedesco":
			return str(ps.dati.get("casella", ""))
		"fine_round":
			return "fine"
		"operazioni":
			return "fine"
	var st: Dictionary = ps.stato
	if st.get("fase", "") != "round":
		return ""
	if int(st.round.get("n", 0)) == 0:
		return "contatto"
	var c := _casella_di(st)
	return c if c != "" else _chiave_fase

# ------------------------------------------------------------------ scheda dell’azione
func _col(testo: String, colore: String) -> String:
	return "[color=#%s]%s[/color]" % [colore, testo]

func _dado(n: int) -> String:
	return "[bgcolor=#e9dfc3][color=#1c1f16][b] %d [/b][/color][/bgcolor]" % n

func _nome_vis(st: Dictionary, id: String) -> String:
	var x: Dictionary = st.get("unita", {}).get(id, p.u(id))
	if x.is_empty():
		return id
	if x.lato == "de":
		return "tedesco %d (%s)" % [int(x.num), x.lettera]
	return "%s %s" % [x.lettera, x.nome]

func _pedina_scheda(x: Dictionary) -> void:
	var chiave := ("us_" if x.lato == "us" else "ge_") + str(x.lettera)
	var tex: Texture2D = mappa.trame.get(chiave + ("_acc" if x.get("postura", "") == "crouching" else ""), mappa.trame.get(chiave))
	sch_pedina.texture = tex
	sch_pedina.visible = tex != null

func _prepara_scheda(ps: Dictionary) -> void:
	for v in _adattivi:
		v["alt"] = 0.0
	_perche_righe = []
	_perche_par = []
	_esito_righe = []
	_tipo_passo = str(ps.tipo)
	sch_esito.scroll_following = not (_tipo_passo in ["consapevolezza", "iniziativa"])
	sch_tabella.visible = false
	sch_par_box.visible = false
	sch_pedina.visible = false
	sch_testa.visible = true
	sch_faccia.visible = false
	sch_us.visible = false
	for c in sch_us.get_children():
		c.queue_free()
	sch_perche_titolo.text = "PERCHÉ"
	mappa.linee = []
	var d: Dictionary = ps.dati
	var st: Dictionary = ps.stato
	var n := int(d.get("n", st.get("round", {}).get("n", 0)))
	match str(ps.tipo):
		"tedesco":
			var g: Dictionary = st.unita.get(str(d.id), {})
			_titolo_lotto = "TURNO DEL TEDESCO %s" % g.get("lettera", "")
			sch_titolo.text = "TEDESCO %d (%s)" % [int(g.get("num", 0)), g.get("lettera", "")]
			var turni := int(g.get("turni", 1))
			var dove_g := "%s in %s, %s%s · %s" % [g.get("nome", ""), g.get("hex", ""), T.NOMI_POSTURA.get(g.get("postura", ""), ""),
				", ferito" if g.get("ferito", false) else "", "turno 1 di 2" if turni == 2 else "turno unico o ultimo"]
			sch_par.text = "PARAGRAFO %d" % int(d.paragrafo)
			sch_par_box.visible = true
			var faccia := _faccia_carta(_percorso_carta(g))
			sch_faccia.texture = faccia
			sch_faccia.custom_minimum_size = Vector2(CARTA_W, CARTA_W * faccia.get_height() / maxf(1.0, faccia.get_width()))
			sch_faccia.visible = true
			sch_testa.visible = false
			sch_tabella.mostra(p.missione.tedeschi[str(int(g.get("num", 0)))], str(d.colonna), int(d.numero))
			sch_tabella.visible = true
			_perche_righe.append(_col(dove_g[0].to_upper() + dove_g.substr(1) + ".", C_TENUE))
			var motivo := "Colonna C %s: la Condizione in corso." % d.colonna
			if d.motivo == "autoconservazione":
				motivo = "Colonna S, autoconservazione: ha un americano nello stesso esagono o adiacente."
			elif d.motivo == "reazione":
				motivo = "Colonna R-%s: reazione speciale decisa da un paragrafo." % d.colonna
			var numero := "Numero d’azione %s %s" % [_dado(int(d.numero)), "appena tirato, vale per tutti i tedeschi di questo turno." if d.get("numero_tirato", false) else "(lo stesso per tutti i tedeschi di questo turno)."]
			var vede: Array = d.get("vede", [])
			var visti := "Non vede nessun americano." if vede.is_empty() else "Vede: " + ", ".join(vede.map(func(id): return str(st.unita.get(id, {}).get("lettera", id)))) + ("" if not linee_vista else " (linee tratteggiate sulla mappa)") + "."
			_perche_righe.append(numero + " " + motivo + " " + visti)
			for id in vede:
				var a: Dictionary = st.unita.get(id, {})
				if linee_vista and a.get("hex", "") != "" and g.get("hex", "") != "":
					mappa.linee.append({"da": g.hex, "a": a.hex, "colore": Color(0.72, 0.85, 1.0, 0.6)})
		"consapevolezza":
			_titolo_lotto = "ROUND %d · CONSAPEVOLEZZA" % n
			sch_titolo.text = "CONSAPEVOLEZZA"
			sch_sotto.text = "Round %d: chi si accorge del nemico?" % n
			if n == 1:
				_perche_righe.append("Round 1: ogni soldato che [b]vede[/b] il tedesco appena comparso tira un dado. Se non supera la sua Percezione (PC) si accorge del nemico. Chi resta inconsapevole non riceve turni in questo Round.")
			elif n == 2:
				_perche_righe.append("Round 2: chi non è ancora consapevole ritenta il controllo di Percezione, anche se è fuori mappa. Dal Round 3 tutti saranno consapevoli.")
			else:
				_perche_righe.append("Dal Round 3 tutti i soldati attivi sono consapevoli: nessun dado.")
			_perche_righe.append(_col("Chi viene attaccato da inconsapevole se ne accorge subito dopo.", C_TENUE))
			var gruppi := {"fuori": [], "non_vede": [], "gia": []}
			for r in d.get("righe", []):
				var nome := "[b]%s[/b]" % _nome_vis(st, str(r.id))
				match str(r.esito):
					"si":
						_esito_righe.append("%s: PC %d, dado %s  %s" % [nome, int(r.pc), _dado(int(r.dado)), _col("si accorge del nemico", C_VERDE)])
					"no":
						_esito_righe.append("%s: PC %d, dado %s  %s" % [nome, int(r.pc), _dado(int(r.dado)), _col("non si accorge di nulla", C_ROSSO)])
					"auto":
						_esito_righe.append("%s: %s" % [nome, _col("consapevole senza tirare (lo dice il paragrafo)", C_VERDE)])
					"auto_no":
						_esito_righe.append("%s: %s" % [nome, _col("inconsapevole in questo Round (lo dice il paragrafo)", C_ROSSO)])
					_:
						if gruppi.has(str(r.esito)):
							gruppi[str(r.esito)].append(str(st.unita.get(str(r.id), {}).get("lettera", r.id)))
			if not gruppi.gia.is_empty():
				_esito_righe.append("[b]%s[/b]: %s" % [", ".join(gruppi.gia), _col("già consapevoli", C_VERDE)])
			if not gruppi.non_vede.is_empty():
				_esito_righe.append("[b]%s[/b]: %s" % [", ".join(gruppi.non_vede), _col("non vedono il tedesco, restano inconsapevoli", C_TENUE)])
			if not gruppi.fuori.is_empty():
				_esito_righe.append("[b]%s[/b]: %s" % [", ".join(gruppi.fuori), _col("fuori mappa, nel Round 1 non tirano", C_TENUE)])
			if n > 2:
				_esito_righe.append(_col("Tutti consapevoli.", C_VERDE))
		"evento":
			_titolo_lotto = "ROUND %d · EVENTO" % n
			sch_titolo.text = "EVENTO"
			sch_sotto.text = "Round %d: controllo Evento" % n
			_perche_righe.append("Dal Round 2 ogni Round si apre con un controllo Evento: due dadi sommati, letti sulla colonna Eventi della carta della Condizione.")
			if d.has("somma"):
				var rif := str(d.get("rif", "NONE"))
				_perche_righe.append("Dadi %s + %s = [b]%d[/b]: %s" % [_dado(int(d.a)), _dado(int(d.b)), int(d.somma), "nessun evento." if rif == "NONE" else "si legge il paragrafo " + rif.get_slice(":", rif.get_slice_count(":") - 1) + "."])
		"iniziativa":
			_titolo_lotto = "ROUND %d · INIZIATIVA" % n
			sch_titolo.text = "INIZIATIVA"
			sch_sotto.text = "Round %d: chi ha il vantaggio e quanti turni ha ciascuno" % n
			var vant: String = "AMERICANO" if d.vant == "us" else "TEDESCO"
			var nota := ""
			if d.get("forzato", false):
				nota = " (lo decide il paragrafo di attivazione)"
			elif int(d.du) == int(d.dt):
				nota = " (in parità va ai tedeschi)"
			_perche_righe.append("Dado americano %s   dado tedesco %s   vantaggio [b]%s[/b]%s." % [_dado(int(d.du)), _dado(int(d.dt)), vant, nota])
			_perche_righe.append("Ognuno incrocia il dado del suo lato con la propria Iniziativa (IN) sulla pista: 2 turni, 1 turno o panico. I numeri rossi mandano nel panico solo gli americani [b]fuori comando[/b]. I feriti hanno al massimo 1 turno.")
			var primo := "americani" if d.vant == "us" else "tedeschi"
			var secondo := "tedeschi" if d.vant == "us" else "americani"
			_perche_righe.append(_col("Ordine: 2 turni %s, 2 turni %s, 1 turno %s, 1 turno %s." % [primo, secondo, primo, secondo], C_TENUE))
			for r in d.get("righe", []):
				var x: Dictionary = st.unita.get(str(r.id), {})
				var nome := "[b]%s[/b] (IN %d)" % [_nome_vis(st, str(r.id)), int(x.get("IN", 0))]
				var colore := C_USA if x.get("lato", "us") == "us" else C_DE
				var testo := ""
				if r.panico:
					testo = _col("PANICO" + (": numero rosso e fuori comando" if r.get("rosso", false) and not r.get("comando", true) else ""), C_ROSSO)
				else:
					testo = "%d turn%s" % [int(r.turni), "o" if int(r.turni) == 1 else "i"]
					if r.get("paragrafo", false):
						testo += " (dal paragrafo)"
					elif r.get("ferito", false):
						testo += " (ferito)"
					elif r.get("rosso", false):
						testo += " (numero rosso, ma è in comando)"
				_esito_righe.append("%s: %s" % [_col(nome, colore), testo])
			var ignari: Array = []
			for x in st.unita.values():
				if x.lato == "us" and x.stato in ["attivo", "fuori"] and not x.get("consapevole", false):
					ignari.append(str(x.lettera))
			if not ignari.is_empty():
				ignari.sort()
				_esito_righe.append(_col("Inconsapevoli, senza turni: " + ", ".join(ignari), C_TENUE))
		"attivazione":
			_titolo_lotto = "CONTATTO!"
			sch_titolo.text = "CONTATTO!"
			sch_sotto.text = "Un tedesco entra in gioco"
			if st.get("fase", "") == "round":
				_perche_righe.append("Un paragrafo attiva un altro nemico: entra nel Round in corso e riceve i suoi turni.")
			else:
				_perche_righe.append("Un paragrafo attiva un nemico: le Operazioni si interrompono e iniziano i [b]Round[/b]. Prima si vede chi si accorge del pericolo, poi si tira l’iniziativa e si agisce a turni.")
		"condizione":
			_titolo_lotto = "CAMBIO DI CONDIZIONE"
			sch_titolo.text = "CONDIZIONE %d" % int(d.get("n", 0))
			sch_sotto.text = "La missione cambia passo"
			_perche_righe.append("Si passa alla Condizione %d: cambiano i paragrafi letti negli esagoni, la colonna usata dai tedeschi e il livello di attivazione. I segnalini Evento vengono tolti e si ricontrollano gli esagoni occupati dalla squadra." % int(d.get("n", 0)))
		"fine_round":
			_titolo_lotto = "FINE DEL ROUND %d" % n
			sch_titolo.text = "FINE ROUND %d" % n
			sch_sotto.text = "Tutti hanno agito"
			_perche_righe.append("Chi era in panico si getta a terra. Se sulla mappa resta almeno un tedesco attivo comincia un nuovo Round, altrimenti riprendono le Operazioni.")
		"operazioni":
			_titolo_lotto = "RIPRENDONO LE OPERAZIONI"
			sch_titolo.text = "OPERAZIONI"
			sch_sotto.text = "Nessun tedesco attivo"
			_perche_righe.append("Non ci sono più tedeschi attivi sulla mappa: i Round finiscono e la squadra torna a muoversi liberamente. Al prossimo contatto tutti ripartono inconsapevoli.")
		_:
			_titolo_lotto = ("ROUND %d · TURNO AMERICANO" % n) if st.get("fase", "") == "round" and n > 0 else ("ROUND" if st.get("fase", "") == "round" else "OPERAZIONI")
			var attori: Array = _attori_comando.filter(func(id): return st.get("unita", {}).has(id))
			if attori.is_empty():
				sch_titolo.text = "LA SQUADRA"
				sch_sotto.text = ""
			else:
				var a: Dictionary = st.unita[attori[0]]
				_pedina_scheda(a)
				if not a.get("carro_us", false) and not a.get("artiglieria", false):
					sch_us.add_child(_carta_americana(a, true))
					sch_us.visible = true
					sch_testa.visible = false
				sch_titolo.text = ("%s %s" % [a.lettera, str(a.nome).to_upper()]) if attori.size() == 1 else "GRUPPO " + ", ".join(attori)
				sch_sotto.text = "Turno americano" if st.get("fase", "") == "round" else "Operazioni: la squadra avanza"
			sch_perche_titolo.text = "PERCHÉ · LA CARTA DELLA CONDIZIONE"
	sch_titolo.add_theme_font_size_override("font_size", 18 if sch_titolo.text.length() <= 11 else 15)
	_render_scheda()

## Sottilissima linea tra un paragrafo e il successivo, nei box PERCHÉ e COSA SUCCEDE.
const SEPARATORE := "\n[hr width=100% height=1 color=#6f6a52]"

func _render_scheda() -> void:
	# Il paragrafo più recente sta in alto; quelli che l’hanno preceduto restano sotto, attenuati.
	var righe: Array = _perche_righe.duplicate()
	for i in range(_perche_par.size() - 1, -1, -1):
		righe.append(_perche_par[i] if i == _perche_par.size() - 1 else _col(_perche_par[i].replace("[b]", "").replace("[/b]", ""), "8f8866"))
	sch_perche.text = SEPARATORE.join(righe)
	sch_esito.text = SEPARATORE.join(_esito_righe)
	_pianifica_adatta()

## Riga della cronaca dentro la scheda dell’azione.
func _scheda_riga(v: Dictionary) -> void:
	if _tipo_passo in ["consapevolezza", "iniziativa"] and str(v.t) in ["dado", "info"]:
		return  # già riassunto, soldato per soldato, nella scheda
	var x: String = str(v.x).replace("[", "[lb]")
	if _tipo_passo == "tedesco" and x.begins_with("Numero d’azione tedesco"):
		return  # già nel box PERCHÉ
	match str(v.t):
		"par":
			var pid: String = v.get("id", "")
			_perche_par.append("%s  %s" % [_col("[b]§ %s[/b]" % pid, "f2d98c"), x])
		"dado":
			_esito_righe.append(_col("   " + x, "cfc6a0"))
		"danno":
			_esito_righe.append(_col("[b]%s[/b]" % x, C_ROSSO))
		"pv":
			_esito_righe.append(_col("[b]%s[/b]" % x, C_VERDE))
		"attivazione", "condizione":
			_esito_righe.append(_col("[b]%s[/b]" % x, "ffb347"))
		"combattimento":
			_esito_righe.append("[b]%s[/b]" % x)
		"tedesco":
			if not x.begins_with("Turno del"):
				_esito_righe.append(_col(x, C_DE))
		"round", "titolo":
			pass
		"errore":
			_esito_righe.append(_col(x, C_ROSSO))
		_:
			_esito_righe.append(x)
	_render_scheda()

## Dati di un effetto dentro la scheda: il calcolo del tiro prima dei dadi.
func _scheda_fx(v: Dictionary) -> void:
	match str(v.fx):
		"tiro":
			if int(v.get("base", -1)) >= 0:
				var parti: Array = ["base %d (%s)" % [int(v.base), v.get("gittata", "")]]
				for m in v.get("mods", []):
					parti.append("%s %+d" % [m[0], int(m[1])])
				_esito_righe.append(_col("   Calcolo: %s = colpisce con 0–%d (%d%%)" % [", ".join(parti), int(v.prob), (int(v.prob) + 1) * 10], "cfc6a0"))
			else:
				_esito_righe.append(_col("   Probabilità fissata dal paragrafo: colpisce con 0–%d (%d%%)" % [int(v.prob), (int(v.prob) + 1) * 10], "cfc6a0"))
			_render_scheda()
		"attore":
			pass

# ------------------------------------------------------------------ rapporto
func _bbcode(voci: Array, attenuato := false) -> String:
	var out: Array = []
	for v in voci:
		var x: String = str(v.x).replace("[", "[lb]")
		if attenuato:
			var pre := ""
			match str(v.t):
				"par":
					pre = "§ %s  " % v.get("id", "")
					x = x.replace("\n", " ")
				"dado":
					pre = "    "
				"round", "titolo", "fine":
					x = "— %s —" % x
			out.append(pre + x)
			continue
		match str(v.t):
			"par":
				var pid: String = v.get("id", "")
				var tipo: String = p.paragrafi.get(pid, {}).get("tipo", "")
				var colore := "#7a2a1c" if tipo != "azione" else "#3d4a5c"
				out.append("[color=%s][b]§ %s[/b][/color]  %s" % [colore, pid, x.replace("\n", "\n      ")])
			"dado":
				out.append("[color=#5e5440]    %s[/color]" % x)
			"danno":
				out.append("[color=#a52a1f][b]%s[/b][/color]" % x)
			"pv":
				out.append("[color=#3f6b2f][b]%s[/b][/color]" % x)
			"condizione", "attivazione":
				out.append("[color=#a52a1f][b]%s[/b][/color]" % x)
			"round", "titolo", "fine":
				out.append("[b]— %s —[/b]" % x)
			"combattimento":
				out.append("[b]%s[/b]" % x)
			"tedesco":
				out.append("[color=#3d4a5c]%s[/color]" % x)
			"errore":
				out.append("[color=#a52a1f]%s[/color]" % x)
			_:
				out.append(x)
	return "\n".join(out)

func _aggiorna_rapporto(ricostruisci := false) -> void:
	if ricostruisci:
		_lotto = 0
	_mostrate = _lotto
	_render_rapporto(false)

## Cronaca: righe precedenti attenuate, poi la sequenza corrente con la riga in corso evidenziata.
func _render_rapporto(evidenzia: bool) -> void:
	var cron: Array = p.s.cronaca
	var inizio_lotto := maxi(0, cron.size() - _lotto)
	var vecchie: Array = cron.slice(maxi(0, inizio_lotto - 140), inizio_lotto)
	var testo := ""
	if not vecchie.is_empty():
		testo = "[color=#8c8371]" + _bbcode(vecchie, true) + "[/color]"
	if _lotto > 0:
		testo += ("\n\n" if testo != "" else "") + "[center][b][color=#7a2a1c]—  ULTIMA SEQUENZA  —[/color][/b][/center]"
		var nuove: Array = cron.slice(inizio_lotto, inizio_lotto + _mostrate)
		for i in nuove.size():
			var riga := _bbcode([nuove[i]])
			if evidenzia and i == nuove.size() - 1:
				riga = "[bgcolor=#f2d98c]" + riga + "[/bgcolor]"
			testo += "\n" + riga
	rapporto.text = testo
	titolo_rapporto.text = ("RAPPORTO · " + _titolo_lotto) if riproducendo else "RAPPORTO DI COMBATTIMENTO"

# =================================================================== finestre
func _apri_finestra(contenuto: Control, larghezza := 760.0) -> void:
	for c in finestra.get_children():
		c.queue_free()
	finestra.add_child(contenuto)
	finestra.custom_minimum_size = Vector2(larghezza, 0)
	velo.move_to_front()
	finestra.move_to_front()
	velo.visible = true
	finestra.visible = true
	finestra.reset_size()
	await get_tree().process_frame
	finestra.reset_size()
	finestra.position = ((size - finestra.size) / 2.0).max(Vector2(10, 10))

func _chiudi_finestra() -> void:
	finestra.visible = false
	velo.visible = false

func _intestazione(vb: VBoxContainer, titolo: String, sotto := "") -> void:
	vb.add_child(Tema.titolo(titolo, 30, Tema.INCHIOSTRO))
	if sotto != "":
		vb.add_child(Tema.etichetta(sotto, Tema.testo_bold, 15, Tema.ROSSO))
	var linea := ColorRect.new()
	linea.color = Tema.INCHIOSTRO_TENUE
	linea.custom_minimum_size = Vector2(0, 2)
	vb.add_child(linea)

func _paragrafo(vb: VBoxContainer, testo: String, dim := 16, a_macchina := false) -> void:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.text = testo
	l.add_theme_font_override("normal_font", Tema.macchina if a_macchina else Tema.testo)
	l.add_theme_font_override("bold_font", Tema.testo_bold)
	l.add_theme_font_size_override("normal_font_size", dim if a_macchina else dim + 1)
	l.add_theme_font_size_override("bold_font_size", dim if a_macchina else dim + 1)
	l.add_theme_color_override("default_color", Tema.INCHIOSTRO)
	vb.add_child(l)

func _mostra_briefing(c_e_salvataggio: bool, solo_lettura := false) -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_ordine_missione(vb, p.missione, p.numero, clampf(size.y * 0.2, 110.0, 190.0))
	var bb := HBoxContainer.new()
	bb.alignment = BoxContainer.ALIGNMENT_END
	if solo_lettura:
		bb.add_child(Tema.bottone("Chiudi", _chiudi_finestra))
	else:
		if c_e_salvataggio:
			bb.add_child(Tema.bottone("Altra missione", func(): _chiudi_finestra(); _scegli_missione()))
			bb.add_child(Tema.bottone("Ricomincia", func(): _chiudi_finestra(); _nuova()))
			var r := Tema.bottone("Riprendi la partita", _chiudi_finestra)
			bb.add_child(r)
		else:
			bb.add_child(Tema.bottone("Altra missione", func(): _chiudi_finestra(); _scegli_missione()))
			bb.add_child(Tema.bottone("Regole in breve", _mostra_regole))
			bb.add_child(Tema.bottone("Agli ordini: inizia", func(): _chiudi_finestra(); _seleziona_primo()))
	vb.add_child(bb)
	_apri_finestra(vb, 820)

## Testo dell’ordine di missione (briefing, ingresso, vittoria, regole speciali) della missione n.
func _ordine_missione(vb: VBoxContainer, m: Dictionary, n: int, alt_immagine: float) -> void:
	_intestazione(vb, "ORDINE DI MISSIONE", "MISSIONE %d · %s · RISERVATO" % [n, str(m.titolo).to_upper()])
	var percorso_img := "res://assets/missioni/missione%d.jpg" % n
	if alt_immagine > 0.0 and ResourceLoader.exists(percorso_img):
		var img := TextureRect.new()
		img.texture = load(percorso_img)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		img.custom_minimum_size = Vector2(0, alt_immagine)
		img.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		img.clip_contents = true
		vb.add_child(img)
	_paragrafo(vb, m.briefing, 16, true)
	var livelli: Array = []
	var chiavi: Array = m.attivazione.keys()
	chiavi.sort()
	for k in chiavi:
		livelli.append("Condizione %s: 0–%d" % [k, int(m.attivazione[k])])
	var att := ("Livelli di attivazione: " + "; ".join(livelli) + ".") if not livelli.is_empty() else "Nessun livello di attivazione: i tedeschi entrano per evento casuale."
	_paragrafo(vb, "[b]Ingresso.[/b] " + m.ingresso + " " + att, 15)
	_paragrafo(vb, str(m.get("vittoria_testo", "[b]Vittoria: 13 PV.[/b] La missione termina in uno di due modi:\n1. Un soldato attivo nell’edificio T8, un soldato negli edifici K13–L13 e un soldato attivo sull’altura di sud-est da cui si vede tutta la strada, senza tedeschi attivi sulla mappa: ottieni 4 PV in più.\n2. Tutti i soldati attivi escono dalla mappa da A1–J1.\nPerdi 2 PV per ogni americano ucciso o incapacitato. Un incapacitato non costa PV se lo porti fuori mappa da A1–J1 o, con il primo finale, in uno dei due edifici. Altri PV si scoprono durante la missione.")), 15)
	if m.has("regole_testo"):
		_paragrafo(vb, m.regole_testo, 15)

func _seleziona_primo() -> void:
	selezione = ["A"]
	_aggiorna_tutto()

func _mostra_regole() -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_intestazione(vb, "REGOLE IN BREVE", "Ambush! · Victory Games 1983 · edizione digitale")
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 520)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(inner)
	_paragrafo(inner, "[b]Operazioni.[/b] Finché non ci sono tedeschi attivi muovi i soldati uno alla volta o in gruppo (stesso esagono e postura), un esagono per volta, senza limiti. Ogni esagono raggiunto richiede un [b]controllo di paragrafo[/b]: il motore legge la carta Condizione nella finestrella e risolve il paragrafo. «Evento» fa tirare due dadi sulla colonna degli eventi casuali e lascia un segnalino Evento (nessun altro controllo in quell’esagono finché non cambia la Condizione).", 15)
	_paragrafo(inner, "[b]Controlli.[/b] Percezione: un dado ≤ PC del soldato (il PC più alto nell’esagono). Attivazione: un dado ≤ livello della Condizione. Lo 0 riesce sempre, il 9 fallisce sempre. Quando un tedesco si attiva iniziano i [b]Round[/b].", 15)
	_paragrafo(inner, "[b]Round.[/b] 1) Consapevolezza (Round 1 e 2): chi vede il nemico tira la percezione; dal Round 3 tutti sono consapevoli. 2) Evento (dal Round 2). 3) Iniziativa: un dado per parte; chi fa di più ha il vantaggio (pari: tedeschi). Sulla pista ogni soldato riceve 2 turni, 1 turno o panico secondo la sua iniziativa; i numeri rossi fanno andare nel panico gli americani [b]fuori comando[/b] (somma delle iniziative nell’esagono, più quella del comandante entro 2 esagoni, inferiore a 5). Agiscono prima i 2 turni in vantaggio, poi in svantaggio, poi gli 1 turno.", 15)
	_paragrafo(inner, "[b]Azioni nel turno.[/b] Un cambio di postura gratuito (non ai feriti), poi una sola azione: muovere (PM secondo il terreno; accovacciati si striscia di un esagono), muovere e fare un tiro rapido (metà PM), tiro mirato, due tiri rapidi, assalto o carica d’assalto, granata, preparare il bazooka, disinceppare, equipaggiamento, trascinare un ferito, cedere il turno o allertare (comandante), passare.", 15)
	_paragrafo(inner, "[b]Tiro.[/b] Probabilità base: stesso esagono 8, adiacente 6, corta 5, media 4, lunga 3. Modificatori: abilità (WS), tiro rapido −2, tiratore ferito −1, terreno e postura del bersaglio (scoperto: in piedi +1, prono −1; bosco −2/−3/−4…). Poi: inceppamento (percentuale), colpo (un dado ≤ probabilità), danno (panico, ferita, incapacitato, ucciso), consumo del caricatore. Le armi automatiche con tiro mirato possono colpire più bersagli nello stesso esagono.", 15)
	_paragrafo(inner, "[b]Tedeschi.[/b] Agiscono da soli: la loro carta incrocia il numero d’azione tedesco con la Condizione, la reazione speciale o l’autoconservazione (se un americano è nello stesso esagono o adiacente). Si muovono solo seguendo i riferimenti rossi della carta Condizione.", 15)
	_paragrafo(inner, "[b]Come si legge lo schermo.[/b] La barra in alto mostra sempre la fase in corso. Ogni azione viene mostrata un passo alla volta nella scheda sotto la mappa: chi agisce, perché (la carta e il dado che l’hanno deciso) e cosa succede. «Continua» (Spazio) passa al passo successivo; «Modo: automatico» fa scorrere tutto da solo. Le linee di tiro restano sulla mappa con l’esito fino al tuo comando successivo.", 15)
	_paragrafo(inner, "[b]Comandi.[/b] Mouse: rotella per lo zoom, trascina per spostare la mappa, passaggio sopra un esagono per terreno, linea di vista e probabilità. Tocco: un dito trascina, due dita pizzicano per lo zoom, un tocco su un esagono lo sceglie e ne mostra le informazioni. Esc annulla la modalità. La partita si salva da sola sul dispositivo.", 15)
	vb.add_child(sc)
	var bb := HBoxContainer.new()
	bb.alignment = BoxContainer.ALIGNMENT_END
	bb.add_theme_constant_override("separation", 8)
	bb.add_child(Tema.bottone("Manuale completo", func(): _chiudi_finestra(); tutorial.mostra_indice(), "Tutte le regole spiegate, capitolo per capitolo"))
	bb.add_child(Tema.bottone("Chiudi", func(): _chiudi_finestra(); if pagina_missioni == null and p.s.cronaca.size() <= 3: _mostra_briefing(false)))
	vb.add_child(bb)
	_apri_finestra(vb, 860)

## Immagine della carta: per i tedeschi la carta della missione (ridisegnata con la foto, oppure l’originale stampata
## per Move Out!, Purple Heart e Silver Star); per gli americani la carta base.
var _facce: Dictionary = {}

## Parte alta della carta tedesca (titolo, immagine, caratteristiche): taglia dove comincia la tabella nera.
func _faccia_carta(percorso: String) -> Texture2D:
	if _facce.has(percorso):
		return _facce[percorso]
	var tex: Texture2D = load(percorso)
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var w := img.get_width()
	var h := img.get_height()
	var taglio := int(h * 0.40) if w > h else int(h * 0.69)
	if h > w:
		for y in range(int(h * 0.5), h):
			var somma := 0.0
			var n := 0
			for x in range(int(w * 0.1), int(w * 0.9), 4):
				somma += img.get_pixel(x, y).get_luminance()
				n += 1
			if n > 0 and somma / n < 0.18:
				taglio = y
				break
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(0, 0, w, taglio)
	_facce[percorso] = at
	return at

func _percorso_carta(x: Dictionary) -> String:
	if x.lato == "us":
		return "res://assets/carte/us05.jpg"
	var num := int(x.get("num", 0))
	var n := int(p.numero)
	var modulo := "base" if n <= 8 else ("mo" if n <= 12 else ("ph" if n <= 18 else "ss"))
	var candidati: Array = []
	if not bool(_pref_grafica.get("carte", true)) and modulo != "base":
		candidati.append("res://assets/carte/orig/%s/ge%02d.jpg" % [modulo, num])
	if modulo == "base":
		candidati.append("res://assets/carte/base/ge%02d.jpg" % num)
	candidati.append("res://assets/carte/nuove/m%d/ge%02d.jpg" % [n, num])
	candidati.append("res://assets/carte/orig/%s/ge%02d.jpg" % [modulo, num])
	for c in candidati:
		if ResourceLoader.exists(c):
			return c
	return "res://assets/carte/us05.jpg"

func _mostra_carta(x: Dictionary) -> void:
	var vb := VBoxContainer.new()
	var tr := TextureRect.new()
	tr.texture = load(_percorso_carta(x))
	tr.custom_minimum_size = Vector2(380, 548)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vb.add_child(tr)
	if x.lato == "de":
		var righe: Array = ["%s · %s" % [p.nome(x), {"attivo": "attivo in " + x.hex}.get(x.stato, x.stato)]]
		if x.reazione != "":
			righe.append("Reazione speciale %s in vigore" % x.reazione)
		for arma in x.armi:
			var st := ""
			if arma.inceppata: st = " (inceppata)"
			if arma.rotta: st = " (rotta)"
			if arma.get("scarica", false): st = " (senza munizioni)"
			righe.append("· " + T.ARMI[arma.tipo].nome + st)
		_paragrafo(vb, "\n".join(righe), 15)
	var bb := HBoxContainer.new()
	bb.alignment = BoxContainer.ALIGNMENT_END
	bb.add_child(Tema.bottone("Chiudi", _chiudi_finestra))
	vb.add_child(bb)
	_apri_finestra(vb, 440)

func _mostra_fine() -> void:
	var f: Dictionary = p.s.fine
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_intestazione(vb, "MISSIONE CONCLUSA", "VITTORIA" if f.get("vinta", false) else "SCONFITTA")
	var righe: Array = ["[b]Punti ottenuti durante la missione:[/b] %d" % int(f.get("pv_partita", 0))]
	for v in p.s.pv:
		righe.append("    %+d  %s" % [int(v.n), v.motivo])
	righe.append("")
	for r in f.get("righe", []):
		righe.append("%+d  %s" % [int(r[1]), r[0]])
	righe.append("")
	righe.append("[b]TOTALE: %d PV[/b] (servono 13)" % int(f.get("totale", 0)))
	_paragrafo(vb, "\n".join(righe), 16)
	var bb := HBoxContainer.new()
	bb.alignment = BoxContainer.ALIGNMENT_END
	bb.add_child(Tema.bottone("Chiudi", _chiudi_finestra))
	bb.add_child(Tema.bottone("Nuova partita", func(): _chiudi_finestra(); _nuova()))
	vb.add_child(bb)
	_apri_finestra(vb, 640)

func _conferma(titolo: String, testo: String, ok: Callable) -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_intestazione(vb, titolo)
	_paragrafo(vb, testo, 16)
	var bb := HBoxContainer.new()
	bb.alignment = BoxContainer.ALIGNMENT_END
	bb.add_child(Tema.bottone("Annulla", _chiudi_finestra))
	bb.add_child(Tema.bottone("Conferma", func(): _chiudi_finestra(); ok.call()))
	vb.add_child(bb)
	_apri_finestra(vb, 520)

func _finestra_equipaggiamento(id: String) -> void:
	var a := p.u(id)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_intestazione(vb, "EQUIPAGGIAMENTO · " + p.nome(a).to_upper(), "Caselle di porto %d/%d · munizioni %d/6" % [p.porte_usate(a), p.porte_massime(a), p.scatole_munizioni(a)])
	_paragrafo(vb, "Raccogliere da un caduto richiede di essere accovacciati; da prono non si raccoglie nulla. Nei Round ogni scambio è un’azione.", 14)
	var griglia := VBoxContainer.new()
	for arma in a.armi:
		var hb := HBoxContainer.new()
		var l := Tema.etichetta("Porta: " + T.ARMI.get(arma.tipo, {}).get("nome", arma.tipo), Tema.macchina, 15, Tema.INCHIOSTRO)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(l)
		hb.add_child(Tema.bottone("Lascia a terra", func(): _chiudi_finestra(); _esito(p.lascia(id, arma.tipo))))
		griglia.add_child(hb)
	for voce in p.oggetti_disponibili(id):
		var hb := HBoxContainer.new()
		var l := Tema.etichetta(("A terra: " if voce.da == "terra" else "") + str(voce.testo), Tema.macchina, 15, Tema.INCHIOSTRO)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(l)
		hb.add_child(Tema.bottone("Prendi", func(): _chiudi_finestra(); _esito(p.prendi(id, voce))))
		griglia.add_child(hb)
	if griglia.get_child_count() == 0:
		_paragrafo(vb, "Niente da scambiare qui.", 15)
	vb.add_child(griglia)
	var bb := HBoxContainer.new()
	bb.alignment = BoxContainer.ALIGNMENT_END
	bb.add_child(Tema.bottone("Chiudi", _chiudi_finestra))
	vb.add_child(bb)
	_apri_finestra(vb, 620)

func _chiedi_nuova() -> void:
	_scegli_missione()

## Elenco delle missioni: quelle pronte si giocano, le altre sono «in preparazione».
const NOMI_MISSIONI := ["Sangue a Saint-Michaux", "Avanzata su Chasoul", "Un freddo mattino in Belgio", "Lancio notturno nel D-Day",
	"Operazione Borseggio", "Gita in canoa fino al Vallo occidentale", "Esca per la trappola", "Corsa verso la Sambre",
	"Le prime luci dell’alba", "Assalto per uccidere", "La nebbia della guerra", "Per la cruna dell’ago",
	"Dispersi", "Ricognizione in forze", "Ritorno a casa", "In guardia", "Sul filo del rasoio", "Il mattino dopo",
	"Fradici", "Facile come bere un bicchier d’acqua", "Sorpresa, sorpresa!", "Un altro ponte di troppo?",
	"Sconosciuti nella notte", "Il blues del mulattiere"]
const DATE_MISSIONI := ["Normandia, giugno 1944", "Francia, agosto 1944", "Belgio, inverno 1944", "Normandia, 6 giugno 1944",
	"Olanda, 4 luglio 1944", "Germania, gennaio 1945", "Mortain, 8 agosto 1944", "Belgio, settembre 1944",
	"Aquisgrana, 11 settembre 1944", "Saint-Lô, 21 giugno 1944", "Ardenne, dicembre 1944", "Parigi, 16 agosto 1944",
	"Francia del nord, 6 giugno 1944", "A sud di Caen, 22 luglio 1944", "Valle del Rodano, 25 agosto 1944",
	"Valle del Rodano, 3 settembre 1944", "Germania occidentale, 15 marzo 1945", "Ardenne, 20 dicembre 1944",
	"Messina, agosto 1943", "Cassino, Natale 1943", "Gela, 19 luglio 1943", "Monte Cassino, gennaio 1944",
	"Linea Gotica, settembre 1944", "Napoli, ottobre 1943"]
var pagina_missioni: Control

## Pagina delle missioni: tutte le 24 schede illustrate in un’unica schermata, senza elenco da scorrere.
## Toccando una scheda si apre il suo ordine di missione, da cui si parte direttamente con la mappa.
var _missione_scelta := 1
var _griglia_missioni: GridContainer

const COLORI_MODULI := {"AMBUSH!": Color("7a2a20"), "MOVE OUT!": Color("4d5a2a"), "PURPLE HEART": Color("5a3a6a"), "SILVER STAR": Color("3a4f63")}

static func _modulo_di(n: int) -> String:
	return "AMBUSH!" if n <= 8 else ("MOVE OUT!" if n <= 12 else ("PURPLE HEART" if n <= 18 else "SILVER STAR"))

## Moduli del carosello: nome, sottotitolo, missioni. La campagna (missioni in fila con la stessa squadra) non c'è ancora.
const MODULI := [
	["AMBUSH!", "Gioco base · missioni 1–8", "Francia, Belgio, Olanda e Germania, 1944–45: la squadra di fanteria contro un nemico che si muove da solo.", [1, 8]],
	["MOVE OUT!", "Espansione · missioni 9–12", "Assalti, ricognizioni notturne e prigionieri da liberare, con i mezzi americani.", [9, 12]],
	["PURPLE HEART", "Espansione · missioni 13–18", "Paracadutisti dispersi, basi navali, ponti da far saltare e treni in corsa.", [13, 18]],
	["SILVER STAR", "Espansione · missioni 19–24", "Sicilia e Italia, 1943–44: sommozzatori, convogli, gallerie e muli.", [19, 24]],
	["CAMPAGNA", "Le missioni in fila con la stessa squadra", "In preparazione: per ora ogni missione si gioca da sola.", []],
]
var _modulo_carosello := 0
var _copertine: Array = []
var _colonna_descrizione: VBoxContainer
var _colonna_opzioni: VBoxContainer
var _opz_a: VBoxContainer
var _opz_b: VBoxContainer
var _bottoni_missione: HBoxContainer
var _carta_descrizione: Control

func _indice_modulo(n: int) -> int:
	return 0 if n <= 8 else (1 if n <= 12 else (2 if n <= 18 else 3))

## Pagina iniziale. A sinistra: il carosello dei moduli (gioco base, espansioni, campagna) e sotto le missioni del
## modulo. A destra: la descrizione della missione scelta con i pulsanti per partire, e sotto tutte le opzioni.
## Su uno schermo in verticale le due colonne stanno una sopra l'altra.
func _scegli_missione(scelta := -1) -> void:
	_chiudi_finestra()
	if pagina_missioni != null:
		pagina_missioni.queue_free()
	var pagina := PanelContainer.new()
	pagina_missioni = pagina
	pagina.mouse_filter = Control.MOUSE_FILTER_STOP
	pagina.add_theme_stylebox_override("panel", Tema.scatola(Tema.OLIVA_SCURO, Color.TRANSPARENT, 0, 0, 0))
	add_child(pagina)
	pagina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margine := MarginContainer.new()
	for lato in ["left", "right", "top", "bottom"]:
		margine.add_theme_constant_override("margin_" + lato, 12)
	pagina.add_child(margine)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	margine.add_child(vb)
	# testata
	var testa := HBoxContainer.new()
	testa.add_theme_constant_override("separation", 14)
	vb.add_child(testa)
	testa.add_child(Tema.titolo("AMBUSH!", 32, Tema.CARTA))
	var sotto := Tema.etichetta("Scegli il modulo, poi la missione: ognuna ha il suo salvataggio.", Tema.testo, 14, Tema.KAKI_SPENTO)
	sotto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sotto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sotto.clip_text = true
	sotto.custom_minimum_size = Vector2(80, 0)
	testa.add_child(sotto)
	var ed := Tema.bottone("Editor delle mappe", _apri_editor_mappe, "Correggi terreno, quote, lati, alberi ed edifici delle mappe")
	ed.custom_minimum_size = Vector2(150, 40)
	ed.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	testa.add_child(ed)
	if p != null and p.s.has("fase"):
		var torna := Tema.bottone("Torna alla partita", func(): _chiudi_pagina_missioni())
		torna.custom_minimum_size = Vector2(150, 40)
		torna.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		testa.add_child(torna)
	var linea := ColorRect.new()
	linea.color = Tema.BORDO
	linea.custom_minimum_size = Vector2(0, 2)
	vb.add_child(linea)
	if scelta > 0:
		_missione_scelta = scelta
	elif p != null and p.numero in Partita.disponibili() and p.s.has("fase"):
		_missione_scelta = p.numero
	else:
		_missione_scelta = _ultima_missione()
	_modulo_carosello = _indice_modulo(_missione_scelta)
	# dall'alto in basso: copertine dei moduli, missioni del modulo in una fascia orizzontale, poi descrizione e opzioni
	var riga_moduli := HBoxContainer.new()
	riga_moduli.add_theme_constant_override("separation", 10)
	riga_moduli.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var largo := size.x >= size.y * 1.6
	riga_moduli.size_flags_stretch_ratio = 1.25 if largo else 0.95
	vb.add_child(riga_moduli)
	_copertine = []
	for i in MODULI.size():
		var cop := _copertina_modulo(i)
		riga_moduli.add_child(cop)
		_copertine.append(cop)
	_griglia_missioni = GridContainer.new()
	_griglia_missioni.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_griglia_missioni.size_flags_stretch_ratio = 1.2 if largo else 1.05
	_griglia_missioni.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_griglia_missioni.add_theme_constant_override("h_separation", 8)
	_griglia_missioni.add_theme_constant_override("v_separation", 8)
	vb.add_child(_griglia_missioni)
	var basso := HBoxContainer.new()
	basso.add_theme_constant_override("separation", 12)
	basso.size_flags_vertical = Control.SIZE_EXPAND_FILL
	basso.size_flags_stretch_ratio = 2.0 if largo else 2.3
	vb.add_child(basso)
	# descrizione della missione (carta) con i pulsanti
	var carta := PanelContainer.new()
	carta.add_theme_stylebox_override("panel", Tema.carta(12))
	carta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carta.size_flags_stretch_ratio = 1.0
	carta.clip_contents = true
	_carta_descrizione = carta
	basso.add_child(carta)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	carta.add_child(cv)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.clip_contents = true
	cv.add_child(sc)
	_colonna_descrizione = VBoxContainer.new()
	_colonna_descrizione.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_colonna_descrizione.add_theme_constant_override("separation", 6)
	sc.add_child(_colonna_descrizione)
	_bottoni_missione = HBoxContainer.new()
	_bottoni_missione.alignment = BoxContainer.ALIGNMENT_END
	_bottoni_missione.add_theme_constant_override("separation", 8)
	cv.add_child(_bottoni_missione)
	# opzioni su due colonne: grafica a sinistra, partita e salvataggi a destra
	var opz := PanelContainer.new()
	opz.add_theme_stylebox_override("panel", Tema.pannello_oliva(10))
	opz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opz.size_flags_stretch_ratio = 1.0
	basso.add_child(opz)
	var rop := HBoxContainer.new()
	rop.add_theme_constant_override("separation", 16)
	opz.add_child(rop)
	for k in 2:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 5)
		rop.add_child(col)
		if k == 0:
			_opz_a = col
		else:
			_opz_b = col
	_colonna_opzioni = _opz_a
	_mostra_modulo(false)
	_mostra_missione_scelta(_missione_scelta)

## Copertina della scatola di un modulo: illustrazione della prima missione, fascia nel colore del modulo con il nome,
## costola a sinistra. Un tocco apre il modulo.
func _copertina_modulo(i: int) -> Control:
	var mod: Array = MODULI[i]
	var colore: Color = COLORI_MODULI.get(mod[0], Color("4a4a3a"))
	var cop := PanelContainer.new()
	cop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cop.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cop.custom_minimum_size = Vector2(90, 70)
	cop.clip_contents = true
	cop.mouse_filter = Control.MOUSE_FILTER_STOP
	cop.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cop.tooltip_text = "%s · %s" % [mod[0], mod[1]]
	cop.add_theme_stylebox_override("panel", Tema.scatola(Color("1c1d15"), Color("5a5a44"), 2, 4, 0))
	cop.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			_apri_modulo(i))
	var img := TextureRect.new()
	img.name = "img"
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var intervallo: Array = mod[3]
	var copertina: int = int(intervallo[0]) if not intervallo.is_empty() else 1
	var percorso := "res://assets/missioni/missione%d.jpg" % copertina
	if ResourceLoader.exists(percorso):
		img.texture = load(percorso)
	cop.add_child(img)
	var piano := HBoxContainer.new()
	piano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piano.add_theme_constant_override("separation", 0)
	cop.add_child(piano)
	var costola := ColorRect.new()
	costola.color = colore.darkened(0.25)
	costola.custom_minimum_size = Vector2(12, 0)
	costola.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piano.add_child(costola)
	var testo := VBoxContainer.new()
	testo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	testo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testo.alignment = BoxContainer.ALIGNMENT_END
	testo.add_theme_constant_override("separation", 0)
	piano.add_child(testo)
	var fascia := PanelContainer.new()
	fascia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fascia.add_theme_stylebox_override("panel", Tema.scatola(Color(colore, 0.93), Color.TRANSPARENT, 0, 0, 8))
	testo.add_child(fascia)
	var fv := VBoxContainer.new()
	fv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fv.add_theme_constant_override("separation", 0)
	fascia.add_child(fv)
	var nome := Tema.titolo(str(mod[0]), 26, Tema.CARTA)
	nome.clip_text = true
	nome.custom_minimum_size = Vector2(40, 0)
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fv.add_child(nome)
	var brevi := ["Gioco base", "Espansione", "Espansione", "Espansione", "In preparazione"]
	var sott := Tema.etichetta(brevi[i] + ((" · missioni %d–%d" % [intervallo[0], intervallo[1]]) if not intervallo.is_empty() else ""), Tema.testo_bold, 14, Tema.OTTONE)
	sott.clip_text = true
	sott.custom_minimum_size = Vector2(40, 0)
	sott.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fv.add_child(sott)
	var cornice := Panel.new()
	cornice.name = "cornice"
	cornice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cornice.add_theme_stylebox_override("panel", Tema.scatola(Color.TRANSPARENT, Tema.OTTONE, 4, 4, 0))
	cop.add_child(cornice)
	return cop

## Tocco su una copertina: si apre il modulo e si sceglie la sua prima missione (o l'ultima già scelta, se è dentro).
func _apri_modulo(i: int) -> void:
	var intervallo: Array = MODULI[i][3]
	if intervallo.is_empty():
		_modulo_carosello = i
		_mostra_modulo(false)
		return
	if _indice_modulo(_missione_scelta) == i:
		_modulo_carosello = i
		_mostra_modulo(false)
	else:
		_mostra_missione_scelta(int(intervallo[0]))

func _gira_carosello(d: int) -> void:
	_apri_modulo(posmod(_modulo_carosello + d, MODULI.size()))

## Disegna le copertine (quella aperta con la cornice d'ottone, le altre più scure) e le missioni del modulo aperto.
func _mostra_modulo(_anima := true, _verso := 1) -> void:
	var mod: Array = MODULI[_modulo_carosello]
	for i in _copertine.size():
		var cop: Control = _copertine[i]
		if not is_instance_valid(cop):
			continue
		var aperta := i == _modulo_carosello
		(cop.get_node("cornice") as Control).visible = aperta
		(cop.get_node("img") as Control).modulate = Color(0.95, 0.95, 0.9) if aperta else Color(0.5, 0.5, 0.47)
	# missioni del modulo
	for c in _griglia_missioni.get_children():
		c.queue_free()
	var intervallo: Array = mod[3]
	if intervallo.is_empty():
		_griglia_missioni.columns = 1
		var vuoto := PanelContainer.new()
		vuoto.add_theme_stylebox_override("panel", Tema.pannello_oliva(16))
		vuoto.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vuoto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := Tema.etichetta("La campagna non c'è ancora: per ora ogni missione si gioca da sola, dal gioco base o dalle espansioni.", Tema.testo, 16, Tema.KAKI)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(160, 0)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vuoto.add_child(l)
		_griglia_missioni.add_child(vuoto)
		return
	var quante: int = int(intervallo[1]) - int(intervallo[0]) + 1
	_griglia_missioni.columns = quante
	var pronte := Partita.disponibili()
	for n in range(int(intervallo[0]), int(intervallo[1]) + 1):
		var sch := _scheda_missione(n, n in pronte, n == _missione_scelta)
		sch.set_meta("numero", n)
		_griglia_missioni.add_child(sch)

## Una riga di opzione: nome e due scelte; quella in vigore è evidenziata.
func _riga_opzione(nome: String, voci: Array, attuale: int, cb: Callable, tip := "") -> void:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	var l := Tema.etichetta(nome, Tema.stencil, 14, Tema.KAKI)
	l.custom_minimum_size = Vector2(88, 0)
	l.clip_text = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.tooltip_text = tip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	riga.add_child(l)
	for i in voci.size():
		var b := Tema.bottone(str(voci[i]), cb.bind(i), tip)
		b.custom_minimum_size = Vector2(72, 32)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 13)
		if i == attuale:
			b.add_theme_color_override("font_color", Color("fff3c4"))
			b.add_theme_stylebox_override("normal", Tema.scatola(Color("6b5a22"), Tema.OTTONE, 2, 3, 6))
		riga.add_child(b)
	_colonna_opzioni.add_child(riga)

func _titolo_opzioni(t: String) -> void:
	var l := Tema.titolo(t, 17, Tema.OTTONE)
	_colonna_opzioni.add_child(l)

## Tutte le opzioni di gioco nella colonna di destra: grafica, partita, salvataggi.
func _mostra_opzioni() -> void:
	if _opz_a == null or not is_instance_valid(_opz_a):
		return
	for c in _opz_a.get_children():
		c.queue_free()
	for c in _opz_b.get_children():
		c.queue_free()
	_colonna_opzioni = _opz_a
	_titolo_opzioni("GRAFICA")
	var g := _pref_grafica
	_riga_opzione("MAPPA", ["Originale", "Realistica"], int(bool(g.mappa)), func(i): _opzione_grafica("mappa", i == 1), "La mappa realistica è un ridisegno moderno: stessi esagoni, stesso terreno")
	_riga_opzione("VISTA", ["2D", "3D"], int(bool(g.get("3d", false))), func(i): _opzione_grafica("3d", i == 1), "Mappa piatta o tavolo in 3D")
	_riga_opzione("PEDINE", ["Originali", "Ridisegnate"], int(bool(g.pedine)), func(i): _opzione_grafica("pedine", i == 1), "Le ridisegnate mostrano il soldato in piedi o accovacciato")
	_riga_opzione("CARTE", ["Originali", "Ridisegnate"], int(bool(g.get("carte", true))), func(i): _opzione_grafica("carte", i == 1), "Carte dei tedeschi; per le missioni 1–8 esistono solo ridisegnate")
	_riga_opzione("METEO", ["Spento", "Acceso"], int(bool(g.get("meteo", true))), func(i): _opzione_grafica("meteo", i == 1), "Neve e pioggia nella vista 3D: solo un effetto")
	_riga_opzione("COMANDO", ["Nascosto", "Mostrato"], int(bool(g.comando)), func(i): _opzione_grafica("comando", i == 1), "Chi è in comando e gli esagoni entro due dal comandante")
	_colonna_opzioni = _opz_b
	_titolo_opzioni("PARTITA")
	_riga_opzione("MODO", ["Passo passo", "Automatico"], int(automatico), func(i): automatico = i == 1; _salva_preferenze(); _aggiorna_bottoni_scheda(); _mostra_opzioni(), "Passo passo: ogni azione aspetta «Continua»")
	_riga_opzione("VELOCITÀ", ["Normale", "Doppia"], int(mappa != null and mappa.velocita > 1.5), func(i): mappa.velocita = 2.5 if i == 1 else 1.0; _salva_preferenze(); _aggiorna_bottoni_scheda(); _mostra_opzioni(), "Velocità delle animazioni")
	_riga_opzione("LINEE", ["Nascoste", "Mostrate"], int(linee_vista), func(i): linee_vista = i == 1; _salva_preferenze(); _applica_linee(); _mostra_opzioni(), "Linee di vista verso i nemici visti")
	_titolo_opzioni("SALVATAGGI")
	var salvate: Array = []
	for n in Partita.disponibili():
		if FileAccess.file_exists(_file_salvataggio(n)) and not _leggi_salvataggio(n).is_empty():
			salvate.append(str(n))
	var n_sc := _missione_scelta
	var ha: bool = str(n_sc) in salvate
	var info := Tema.etichetta("La partita si salva da sola sul dispositivo, una per missione. Missione %d: %s. Missioni con una partita salvata: %s." % [n_sc, "partita salvata" if ha else "nessuna partita salvata", ", ".join(salvate) if not salvate.is_empty() else "nessuna"], Tema.testo, 14, Tema.KAKI_SPENTO)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(160, 0)
	_colonna_opzioni.add_child(info)
	if ha:
		var canc := Tema.bottone("Cancella il salvataggio della missione %d" % n_sc, func(): _conferma("Cancellare il salvataggio?", "La partita salvata della missione %d andrà persa." % n_sc, func(): _cancella_salvataggio(n_sc)))
		canc.custom_minimum_size = Vector2(0, 36)
		canc.clip_text = true
		_colonna_opzioni.add_child(canc)

func _opzione_grafica(chiave: String, valore: bool) -> void:
	_pref_grafica[chiave] = valore
	if chiave == "3d":
		_applica_3d()
	_applica_grafica()
	_salva_preferenze()
	if p != null and p.s.has("fase"):
		_aggiorna_tutto()
	_mostra_opzioni()

func _cancella_salvataggio(n: int) -> void:
	if FileAccess.file_exists(_file_salvataggio(n)):
		DirAccess.remove_absolute(_file_salvataggio(n))
	_mostra_missione_scelta(n)
	_mostra_modulo(false)

## Sceglie la missione n: cornice sulla sua scheda, la sua descrizione e i pulsanti a destra, le opzioni sotto.
## Senza la pagina delle missioni aperta mostra l'ordine di missione in una finestra.
func _mostra_missione_scelta(n: int) -> void:
	_missione_scelta = n
	if pagina_missioni == null or not is_instance_valid(_colonna_descrizione):
		_scegli_missione(n)
		return
	if _indice_modulo(n) != _modulo_carosello:
		_modulo_carosello = _indice_modulo(n)
		_mostra_modulo(false)
	if is_instance_valid(_griglia_missioni):
		for c in _griglia_missioni.get_children():
			if c.has_meta("cornice"):
				(c.get_meta("cornice") as Panel).visible = int(c.get_meta("numero", 0)) == n
	for c in _colonna_descrizione.get_children():
		c.queue_free()
	for c in _bottoni_missione.get_children():
		c.queue_free()
	var pronte := Partita.disponibili()
	if not n in pronte:
		_intestazione(_colonna_descrizione, "MISSIONE %d" % n, "%s · %s" % [NOMI_MISSIONI[n - 1].to_upper(), DATE_MISSIONI[n - 1].to_upper()])
		_paragrafo(_colonna_descrizione, "Questa missione è ancora in preparazione.", 16)
	else:
		var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/missione%d.json" % n))
		_ordine_missione(_colonna_descrizione, m, n, 0.0)
		var salvata := FileAccess.file_exists(_file_salvataggio(n)) and not _leggi_salvataggio(n).is_empty()
		_bottoni_missione.add_child(Tema.bottone("Regole in breve", _mostra_regole))
		if n == 1:
			var tut := Tema.bottone("Tutorial", func():
				if salvata:
					_conferma("Cominciare il tutorial?", "Il tutorial gioca la missione 1 da capo, spiegando le regole mentre succedono. La partita salvata della missione 1 andrà persa.", _avvia_tutorial)
				else:
					_avvia_tutorial(), "Impara a giocare: la missione 1 con le regole spiegate passo per passo")
			tut.add_theme_color_override("font_color", Tema.OTTONE)
			_bottoni_missione.add_child(tut)
		if salvata:
			_bottoni_missione.add_child(Tema.bottone("Ricomincia", func(): _conferma("Ricominciare la missione?", "La partita salvata della missione %d andrà persa." % n, func(): _chiudi_finestra(); _avvia_missione(n, false, false))))
			var rip := Tema.bottone("Riprendi la partita", func(): _chiudi_finestra(); _avvia_missione(n, true, false))
			rip.add_theme_color_override("font_color", Tema.OTTONE)
			_bottoni_missione.add_child(rip)
		else:
			var via := Tema.bottone("Agli ordini: inizia", func(): _chiudi_finestra(); _avvia_missione(n, false, false))
			via.add_theme_color_override("font_color", Tema.OTTONE)
			_bottoni_missione.add_child(via)
	for b in _bottoni_missione.get_children():
		b.custom_minimum_size = Vector2(0, 42)
	_mostra_opzioni()
	_adatta_descrizione()

## Fa stare la descrizione nella carta senza scorrimento: se il testo è troppo lungo rimpicciolisce i caratteri, a passi.
func _adatta_descrizione() -> void:
	var col := _colonna_descrizione
	if col == null or not is_instance_valid(col):
		return
	var sc := col.get_parent() as Control
	var fattore := 1.0
	for tentativo in 7:
		await get_tree().process_frame
		if not is_instance_valid(col) or col != _colonna_descrizione:
			return
		var serve := col.get_combined_minimum_size().y
		var c_e := sc.size.y
		if serve <= c_e + 1.0 or fattore <= 0.55:
			return
		fattore = maxf(0.55, fattore * maxf(0.8, c_e / serve))
		for l in col.get_children():
			if l is RichTextLabel:
				if not l.has_meta("dim0"):
					l.set_meta("dim0", l.get_theme_font_size("normal_font_size"))
				var d := maxi(10, roundi(float(l.get_meta("dim0")) * fattore))
				l.add_theme_font_size_override("normal_font_size", d)
				l.add_theme_font_size_override("bold_font_size", d)

const Effetti3DMeteo = preload("res://scripts/ui/effetti3d.gd")
const EditorMappeScript = preload("res://scripts/ui/editor_mappe.gd")

## Editor delle mappe a tutto schermo; chiudendolo la partita in corso usa subito le correzioni.
func _apri_editor_mappe() -> void:
	var ed = EditorMappeScript.new()
	add_child(ed)
	ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ed.chiuso.connect(func(cambiate: bool):
		if cambiate and p != null:
			p.ricarica_terreno()
			if mappa.vista3d != null:
				mappa.vista3d._chiave_rilievo = ""
				if mappa.in_3d:
					mappa.vista3d.prepara(mappa)
			mappa.queue_redraw())

func _chiudi_pagina_missioni() -> void:
	if pagina_missioni != null:
		pagina_missioni.queue_free()
		pagina_missioni = null

## Scheda di una missione: illustrazione a tutta scheda, fascia del modulo, numero, nome e data;
## tocco = apre il suo ordine di missione.
func _scheda_missione(n: int, pronta: bool, scelta: bool) -> Control:
	var salvata := pronta and FileAccess.file_exists(_file_salvataggio(n)) and not _leggi_salvataggio(n).is_empty()
	var modulo := _modulo_di(n)
	var scheda := PanelContainer.new()
	scheda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scheda.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scheda.custom_minimum_size = Vector2(120, 110)
	scheda.clip_contents = true
	scheda.add_theme_stylebox_override("panel", Tema.scatola(Color("2b2d22"), Color("8a7c58"), 1, 4, 0))
	scheda.mouse_filter = Control.MOUSE_FILTER_STOP
	scheda.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	scheda.tooltip_text = "Missione %d · %s" % [n, NOMI_MISSIONI[n - 1]]
	scheda.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			_mostra_missione_scelta(n))
	# illustrazione a tutta scheda
	var img := TextureRect.new()
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.size_flags_vertical = Control.SIZE_EXPAND_FILL
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var percorso := "res://assets/missioni/missione%d.jpg" % n
	if ResourceLoader.exists(percorso):
		img.texture = load(percorso)
	if not pronta:
		img.modulate = Color(0.45, 0.45, 0.45)
	scheda.add_child(img)
	var strati := VBoxContainer.new()
	strati.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strati.add_theme_constant_override("separation", 0)
	scheda.add_child(strati)
	# fascia del modulo in alto, con il numero
	var fascia := PanelContainer.new()
	fascia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fascia.add_theme_stylebox_override("panel", Tema.scatola(Color(COLORI_MODULI[modulo], 0.92), Color.TRANSPARENT, 0, 0, 3))
	var fh := HBoxContainer.new()
	fh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fascia.add_child(fh)
	var num := Tema.titolo("%d" % n, 18, Tema.CARTA)
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fh.add_child(num)
	var mod_l := Tema.etichetta(modulo, Tema.testo_bold, 10, Color(Tema.CARTA, 0.85))
	mod_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mod_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mod_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mod_l.clip_text = true
	mod_l.custom_minimum_size = Vector2(40, 0)
	mod_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fh.add_child(mod_l)
	var aria := Control.new()
	aria.custom_minimum_size = Vector2(6, 0)
	aria.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fh.add_child(aria)
	strati.add_child(fascia)
	var vuoto := Control.new()
	vuoto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vuoto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strati.add_child(vuoto)
	# cartiglio in basso: nome, data, stato
	var cart := PanelContainer.new()
	cart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cart.add_theme_stylebox_override("panel", Tema.scatola(Color(Tema.CARTA, 0.93), Color.TRANSPARENT, 0, 0, 4))
	var cv := VBoxContainer.new()
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_theme_constant_override("separation", 0)
	cart.add_child(cv)
	var nome_l := Tema.titolo(NOMI_MISSIONI[n - 1], 15, Tema.INCHIOSTRO)
	nome_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome_l.custom_minimum_size = Vector2(100, 0)
	nome_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_child(nome_l)
	var stato: String = "in preparazione" if not pronta else ("partita salvata" if salvata else str(DATE_MISSIONI[n - 1]))
	var st := Tema.etichetta(stato, Tema.testo_bold if salvata else Tema.testo, 11, Color("8a2a1e") if salvata else Tema.INCHIOSTRO_TENUE)
	st.clip_text = true
	st.custom_minimum_size = Vector2(60, 0)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_child(st)
	strati.add_child(cart)
	# cornice d’ottone sull’ultima missione giocata o scelta
	var cornice := Panel.new()
	cornice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cornice.add_theme_stylebox_override("panel", Tema.scatola(Color.TRANSPARENT, Tema.OTTONE, 3, 4, 0))
	cornice.visible = scelta
	scheda.add_child(cornice)
	scheda.set_meta("cornice", cornice)
	return scheda

## Passa alla missione n: riprende il suo salvataggio o ne comincia una nuova.
func _avvia_missione(n: int, riprendi: bool, con_briefing := true) -> void:
	_chiudi_pagina_missioni()
	p.imposta_missione(n)
	_ricorda_missione(n)
	titolo_missione_l.text = p.titolo_missione().to_upper()
	sottotitolo_l.text = "%s · solitario" % str(p.missione.data)
	mappa.imposta_grafica(bool(_pref_grafica.mappa), bool(_pref_grafica.pedine))
	_applica_3d()
	var dati := _leggi_salvataggio(n) if riprendi else {}
	if not dati.is_empty() and p.carica(dati):
		selezione = []
		modo = ""
		mappa.pulisci_tracce()
		_aggiorna_tutto(true)
		mappa.centra()
		if con_briefing:
			_mostra_briefing(true)
	else:
		_nuova(con_briefing)

func _ultima_missione() -> int:
	if FileAccess.file_exists(ULTIMA):
		var d = JSON.parse_string(FileAccess.get_file_as_string(ULTIMA))
		if d is Dictionary and int(d.get("missione", 1)) in Partita.disponibili():
			return int(d.get("missione", 1))
	return 1

func _ricorda_missione(n: int) -> void:
	var f := FileAccess.open(ULTIMA, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"missione": n}))

func _file_salvataggio(n: int) -> String:
	return "user://ambush_missione%d.json" % n

func _nuova(con_briefing := true) -> void:
	p.nuova(0, true)
	selezione = ["A"]
	modo = ""
	_ultimo_esito = ""
	_ultima_sequenza = []
	mappa.pulisci_tracce()
	mappa.vista_iniziale.call_deferred()
	_salva()
	_aggiorna_tutto(true)
	mappa.centra()
	if con_briefing:
		_mostra_briefing(false)

# =================================================================== salvataggio
func _salva() -> void:
	var f := FileAccess.open(_file_salvataggio(p.numero), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(p.salva()))

func _leggi_salvataggio(n := -1) -> Dictionary:
	var file := _file_salvataggio(p.numero if n < 0 else n)
	if not FileAccess.file_exists(file):
		return {}
	var testo := FileAccess.get_file_as_string(file)
	var d = JSON.parse_string(testo)
	if d is Dictionary and d.get("fase", "") != "fine" and int(d.get("missione", 1)) == (p.numero if n < 0 else n):
		return d
	return {}

func _leggi_preferenze() -> void:
	if not FileAccess.file_exists(PREFERENZE):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PREFERENZE))
	if d is Dictionary:
		automatico = bool(d.get("automatico", false))
		linee_vista = bool(d.get("linee_vista", true))
		_pref_grafica = {"mappa": bool(d.get("mappa_realistica", false)), "pedine": bool(d.get("pedine_nuove", false)), "comando": bool(d.get("mostra_comando", true)), "3d": bool(d.get("vista_3d", false)), "carte": bool(d.get("carte_ridisegnate", true)), "meteo": bool(d.get("meteo", true))}
		_velocita_iniziale = float(d.get("velocita", 1.0))

var _velocita_iniziale := 1.0
var bottone_3d: Button

func _cambia_3d() -> void:
	_pref_grafica["3d"] = not bool(_pref_grafica.get("3d", false))
	_applica_3d()
	_salva_preferenze()

func _applica_3d() -> void:
	var on := bool(_pref_grafica.get("3d", false))
	mappa.imposta_3d(on)
	if bottone_3d != null:
		bottone_3d.text = "2D" if on else "3D"
var _pref_grafica := {"mappa": false, "pedine": false, "comando": true, "carte": true, "meteo": true}

## Finestra della grafica: mappa, pedine e raggio di comando a scelta del giocatore.
func _mostra_grafica() -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_intestazione(vb, "GRAFICA", "Scegli l’aspetto della mappa e delle pedine: le regole non cambiano")
	var voci := [
		["MAPPA", "mappa", "Originale", "Realistica", "La mappa realistica è un ridisegno moderno della stessa mappa, per tutte le missioni (anche Purple Heart, Move Out e Silver Star): stessi esagoni, stesso terreno."],
		["PEDINE", "pedine", "Originali", "Ridisegnate", "Le pedine ridisegnate mostrano il soldato in piedi oppure accovacciato secondo la postura."],
		["CARTE", "carte", "Originali", "Ridisegnate", "Le carte dei tedeschi ridisegnate hanno la foto del soldato. Per le missioni 1–8 esistono solo così; per le altre si può scegliere la carta originale stampata."],
		["METEO", "meteo", "Spento", "Acceso", "Nella vista 3D nevica nelle missioni invernali (3, 11 e 18); nelle altre, in alcune partite, piove. È solo un effetto: le regole non cambiano."],
		["COMANDO", "comando", "Nascosto", "Mostrato", "Mostra sulla mappa chi è in comando e gli esagoni entro due dal comandante."],
	]
	for v in voci:
		var riga := HBoxContainer.new()
		riga.add_theme_constant_override("separation", 10)
		var l := Tema.etichetta(v[0], Tema.stencil, 18, Tema.INCHIOSTRO)
		l.custom_minimum_size = Vector2(120, 0)
		riga.add_child(l)
		for scelta in [false, true]:
			var attiva: bool = bool(_pref_grafica[v[1]]) == scelta
			var b := Tema.bottone(("[x] " if attiva else "[  ] ") + str(v[3] if scelta else v[2]), func(): _scegli_grafica(v[1], scelta))
			b.custom_minimum_size = Vector2(230, 40)
			if attiva:
				b.add_theme_color_override("font_color", Color("fff3c4"))
				b.add_theme_stylebox_override("normal", Tema.scatola(Color("6b5a22"), Tema.OTTONE, 2, 3, 10))
			riga.add_child(b)
		vb.add_child(riga)
		_paragrafo(vb, v[4], 14)
	var bb := HBoxContainer.new()
	bb.alignment = BoxContainer.ALIGNMENT_END
	bb.add_child(Tema.bottone("Chiudi", _chiudi_finestra))
	vb.add_child(bb)
	_apri_finestra(vb, 760)

func _scegli_grafica(chiave: String, valore: bool) -> void:
	_pref_grafica[chiave] = valore
	_applica_grafica()
	_salva_preferenze()
	_aggiorna_tutto()
	_mostra_grafica()

func _applica_grafica() -> void:
	if mappa.mappa_realistica != bool(_pref_grafica.mappa) or mappa.pedine_nuove != bool(_pref_grafica.pedine) \
			or (p != null and mappa.lettera_mappa != p.lettera_mappa().to_lower()):
		mappa.imposta_grafica(bool(_pref_grafica.mappa), bool(_pref_grafica.pedine))
	mappa.mostra_comando = bool(_pref_grafica.comando)
	Effetti3DMeteo.meteo_attivo = bool(_pref_grafica.get("meteo", true))
	mappa.queue_redraw()

func _salva_preferenze() -> void:
	var f := FileAccess.open(PREFERENZE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"automatico": automatico, "velocita": mappa.velocita, "linee_vista": linee_vista,
			"mappa_realistica": _pref_grafica.mappa, "pedine_nuove": _pref_grafica.pedine, "mostra_comando": _pref_grafica.comando, "vista_3d": bool(_pref_grafica.get("3d", false)), "carte_ridisegnate": bool(_pref_grafica.get("carte", true)), "meteo": bool(_pref_grafica.get("meteo", true))}))

func _mostra_legenda() -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_intestazione(vb, "LEGENDA", "Cosa significano i segni sulla mappa e sui pannelli")
	_paragrafo(vb, "[b]Pedine.[/b] Gialle: americani. Grigio-azzurre: tedeschi. Nello stesso esagono stanno affiancate, mai coperte. Bordo ottone: soldato scelto. Bordo verde che pulsa: può agire adesso.", 15)
	_paragrafo(vb, "[b]Stati sulla pedina.[/b] Pedina scurita con un punto di domanda: inconsapevole, non riceve turni. Pallini in basso a destra: turni che gli restano in questo Round. Fascia rossa PANICO: non agisce e a fine Round si getta a terra. Croce rossa: ferito. Segnalino PRONE: prono.", 15)
	_paragrafo(vb, "[b]Comando.[/b] Cerchio verde con la spunta: il soldato è in comando. Cerchio rosso con la croce: è fuori comando, e se il dado d’iniziativa dà un numero rosso per la sua Iniziativa va nel panico. Si è in comando quando le Iniziative dei soldati nello stesso esagono sommano almeno 5, oppure entro due esagoni dal comandante (gli esagoni dorati). Passando su un esagono di destinazione il riquadro in alto dice se lì il soldato resterebbe in comando.", 15)
	_paragrafo(vb, "[b]Linee.[/b] Linea piena con freccia: un tiro, gialla se spara un americano e arancione se spara un tedesco, con l’esito scritto sul bersaglio. Resta finché non dai il comando successivo; i tiri dei passi precedenti si attenuano. Linea tratteggiata rossa: un tedesco che il soldato scelto vede. Linea tratteggiata azzurra: un americano che il tedesco di turno vede. Tratteggio con freccia: un movimento.", 15)
	_paragrafo(vb, "[b]Esagoni.[/b] Verde: dove puoi muovere. Rosso: bersaglio valido, con la probabilità di colpire. Arancione: dove puoi lanciare. Azzurro: compagno che puoi comandare. Bordo ottone fisso: obiettivo della missione.", 15)
	_paragrafo(vb, "[b]Pista dei Round.[/b] Ogni soldato è una casella con la sua lettera, nella riga dei turni che gli restano. La casella con il bordo giallo è quella che sta agendo.", 15)
	var bb := HBoxContainer.new()
	bb.alignment = BoxContainer.ALIGNMENT_END
	bb.add_child(Tema.bottone("Chiudi", _chiudi_finestra))
	vb.add_child(bb)
	_apri_finestra(vb, 860)

# =================================================================== tutorial
## Il tutorial della missione 1: lezioni che si aprono al momento giusto e il manuale completo.
func _costruisci_tutorial() -> void:
	tutorial = TutorialScript.new()
	add_child(tutorial)
	tutorial.zona = _tut_zona
	tutorial.area = func() -> Rect2: return mappa.get_global_rect()
	tutorial.apri_finestra = func(c: Control, w: float): _apri_finestra(c, w)
	tutorial.chiudi_finestra = _chiudi_finestra
	tutorial.chiuso.connect(func(): _tut_fase.call_deferred())
	tutorial.stato = func() -> Dictionary:
		if p == null or p.s.is_empty() or not (p.s.get("tutorial", null) is Dictionary):
			return {}
		return p.s.tutorial

func _tut_zona(nome: String) -> Rect2:
	var c: Control = null
	match nome:
		"barra": c = _barra_pc
		"squadra": c = lista_squadra.get_parent() as Control
		"mappa": c = mappa
		"pista": c = pista.get_parent().get_parent() as Control
		"obiettivi": c = obiettivi_box.get_parent().get_parent() as Control
		"rapporto": c = rapporto.get_parent().get_parent() as Control
		"azioni": c = box_comandi.get_parent() as Control
		"scheda": c = (box_scheda if box_scheda.visible else box_comandi.get_parent()) as Control
	if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
		return Rect2()
	return c.get_global_rect()

func _tut_attivo() -> bool:
	return tutorial != null and tutorial.attivo()

## Missione 1 con il tutorial: una partita nuova in modo passo passo.
func _avvia_tutorial() -> void:
	_chiudi_finestra()
	_avvia_missione(1, false, false)
	p.s["tutorial"] = {"viste": [], "auto": true}
	if automatico:
		automatico = false
		_aggiorna_bottoni_scheda()
	_salva()
	_aggiorna_tutto()

## Aspetta che il giocatore chiuda la lezione, tenendo vivo il controllo della riproduzione.
func _attendi_lezione() -> void:
	while tutorial.bloccante():
		_battito = Time.get_ticks_msec()
		await get_tree().process_frame

## Lezione legata a un passo della riproduzione (una fase del Round, il turno di un tedesco…).
func _tut_passo(ps: Dictionary) -> String:
	match str(ps.get("tipo", "")):
		"attivazione": return "attivazione"
		"consapevolezza": return "consapevolezza"
		"iniziativa": return "iniziativa"
		"tedesco": return "tedeschi"
		"evento": return "eventi"
		"condizione": return "condizione"
	return ""

## Lezione legata a una riga del rapporto (un dado, un paragrafo, un danno…).
func _tut_voce(v: Dictionary) -> String:
	var x := str(v.get("x", ""))
	match str(v.get("t", "")):
		"par":
			return "paragrafi"
		"condizione":
			return "condizione"
		"fine":
			return "punti_vittoria,fine_missione"
		"round":
			if x.begins_with("Iniziano i Round"):
				return "round"
			if x.contains("riprendono le Operazioni"):
				return "fine_round,punti_vittoria"
		"danno":
			if x.contains("è FERITO") or x.contains("è INCAPACITATO") or x.contains("è UCCISO"):
				return "danni"
			if x.contains("in preda al panico"):
				return "panico"
		"info":
			if x.begins_with("Turni:") and x.contains("panico"):
				return "panico"
		"dado":
			var prefissi := [["Controllo di percezione", "percezione"], ["Controllo Evento", "eventi"], ["Controllo di attivazione", "attivazione"],
				["Iniziativa:", "iniziativa"], ["Nuovo numero d’azione tedesco", "tedeschi"], ["Per colpire:", "tiro"], ["Danno:", "danni"],
				["Raffica:", "raffica"], ["Lancio:", "granate"], ["Assalto:", "assalto"], ["Trascinamento", "danni"]]
			for pr in prefissi:
				if x.begins_with(pr[0]):
					return pr[1]
			if x.contains("si inceppa") or x.contains("disinceppa"):
				return "inceppamento"
			if x.contains("consumato un caricatore"):
				return "munizioni"
	return ""

## Lezioni dei momenti in cui decide il giocatore: lo schieramento, le Operazioni, il suo turno.
func _tut_fase() -> void:
	if not _tut_attivo() or riproducendo or tutorial.aperto() or finestra.visible:
		return
	var s := p.s
	if s.fase == "fine":
		if not tutorial.lezione("punti_vittoria"):
			tutorial.lezione("fine_missione")
	elif s.fase == "schieramento":
		tutorial.lezione("benvenuto")
	elif s.fase == "operazioni" and s.pausa == "":
		tutorial.lezione("operazioni")
	elif p.fase_round() and not selezione.is_empty():
		var a := p.u(selezione[0])
		if a.is_empty() or p.puo_agire(a, true) != "":
			return
		if tutorial.lezione("tuo_turno"):
			return
		for arma in a.get("armi", []):
			var tipo := str(arma.get("tipo", ""))
			if tipo == "bazooka" and tutorial.lezione("bazooka"):
				return
			if tipo == "satchel" and tutorial.lezione("cariche"):
				return

## Lezione quando il giocatore sceglie di sparare o lanciare.
func _tut_modo(m: String) -> void:
	if not _tut_attivo() or riproducendo:
		return
	match m:
		"mirato", "rapido": tutorial.lezione("tiro")
		"granata": tutorial.lezione("granate")
		"satchel": tutorial.lezione("cariche")
		"trascina": tutorial.lezione("danni")
