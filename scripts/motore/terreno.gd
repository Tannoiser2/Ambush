class_name Terreno
extends RefCounted
## Terreno della mappa A: tipi, quote, lati speciali, costi di movimento e linea di vista (regola 8).

const E = preload("res://scripts/motore/esagoni.gd")
const DM = preload("res://scripts/motore/dati_mappe.gd")

const BLOCCANTI := ["woods", "brush", "rough", "rubble", "boulder"]
const SCOPERTI := ["clear", "road", "stream", "bridge", "ford", "beach", "wharf", "subpen", "water"]
## Esagoni pieni (serbatoi, monumento): non si entra e bloccano la vista come un edificio.
const PIENI := ["fuel_tank", "monument"]
const EDIFICI := ["stone_building", "wood_building", "bunker"]
const NOMI := {
	"clear": "terreno libero", "road": "strada", "cover": "copertura", "brush": "macchia",
	"woods": "bosco", "rough": "terreno accidentato", "stream": "ruscello", "bridge": "ponte",
	"stone_building": "edificio in pietra", "wood_building": "edificio in legno",
	"crater": "cratere", "rubble": "macerie", "bunker": "bunker",
	"water": "acqua", "beach": "spiaggia", "wharf": "banchina", "subpen": "base dei sottomarini",
	"fuel_tank": "serbatoio di carburante", "monument": "monumento", "vineyard": "vigna",
	"cliff": "dirupo", "boulder": "massi",
}

var esagoni: Dictionary = {}
var lati: Dictionary = {}
## Modifiche durante la partita (crateri, macerie): esagono → tipo.
var modifiche: Dictionary = {}
var _cache_los: Dictionary = {}

var alture: Array = []
## Edifici con un piano superiore: esagono → livelli in più. Viene dai dati della mappa
## (campo «piani» dell'esagono, 2 = piano terra e piano superiore); alcune missioni ne aggiungono altri.
var torri: Dictionary = {}
## Gallerie sotterranee: [{nome, esagoni (in ordine lungo il tratto), ingressi, missioni}].
var gallerie: Array = []
## Muri curvi disegnati nell'editor: per il motore contano solo i lati che attraversano (già in «lati»).
var curve: Array = []

func _init(percorso := "res://data/mappa_a.json") -> void:
	# Le mappe corrette nell'editor (user://mappe) prendono il posto di quelle del gioco.
	var dati: Dictionary = DM.leggi(percorso.get_file().get_basename())
	esagoni = dati.esagoni
	lati = dati.lati
	alture = dati.get("alture_obiettivo", [])
	# vecchio formato: un solo campanile
	if str(dati.get("campanile", "")) != "":
		torri[str(dati.campanile)] = 1
	for h in esagoni:
		var np := int(esagoni[h].get("piani", 1))
		if np > 1:
			torri[str(h)] = np - 1
	gallerie = dati.get("gallerie", [])
	curve = dati.get("curve", [])

## Punti di una curva di Bézier a più tratti (punti: ancora, controllo, controllo, ancora, controllo, …),
## in pixel della mappa, con un punto circa ogni «passo» pixel.
static func punti_curva(punti: Array, passo := 10.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var pv: Array = []
	for q in punti:
		pv.append(Vector2(float(q[0]), float(q[1])))
	if pv.size() < 4:
		for q in pv:
			out.append(q)
		return out
	var i := 0
	while i + 3 < pv.size():
		var a: Vector2 = pv[i]
		var c1: Vector2 = pv[i + 1]
		var c2: Vector2 = pv[i + 2]
		var b: Vector2 = pv[i + 3]
		var lung := a.distance_to(c1) + c1.distance_to(c2) + c2.distance_to(b)
		var n := maxi(2, int(lung / passo))
		for k in n + 1:
			if k == 0 and i > 0:
				continue
			var tt := float(k) / float(n)
			out.append(a.bezier_interpolate(c1, c2, b, tt))
		i += 3
	return out

## Numero di piani dell'edificio nell'esagono (1 = solo piano terra).
func piani(h: String) -> int:
	return 1 + int(torri.get(h, 0)) if ha_piani(h) else 1

## La galleria che vale per una missione (campo «missioni»), o la prima della mappa; {} se non ce ne sono.
func galleria(missione := 0) -> Dictionary:
	for g in gallerie:
		if missione in (g.get("missioni", []) as Array).map(func(x): return int(x)):
			return g
	# una galleria senza missioni vale per tutte
	for g in gallerie:
		if (g.get("missioni", []) as Array).is_empty():
			return g
	return gallerie[0] if not gallerie.is_empty() else {}

## Esagoni della galleria di una missione, in ordine; [] se la mappa non ne ha.
func esagoni_galleria(missione := 0) -> Array:
	return (galleria(missione).get("esagoni", []) as Array).map(func(x): return str(x))

## Vero se l’esagono ha un piano superiore.
func ha_piani(h: String) -> bool:
	return torri.has(h) and not modifiche.has(h)

## Quota che conta per bloccare la vista (il campanile è alto due livelli).
func quota_blocco(h: String) -> int:
	return quota(h) + (int(torri[h]) if ha_piani(h) else 0)

func imposta_modifiche(m: Dictionary) -> void:
	modifiche = m
	_cache_los.clear()

func tipo(h: String) -> String:
	if modifiche.has(h):
		return str(modifiche[h])
	return str(esagoni.get(h, {}).get("t", "clear"))

func nome_tipo(h: String) -> String:
	var t := tipo(h)
	if t == "stream" and ponte(h):
		return "ponte sul ruscello"
	return NOMI.get(t, t)

func quota(h: String) -> int:
	return int(esagoni.get(h, {}).get("q", 1))

func ponte(h: String) -> bool:
	return bool(esagoni.get(h, {}).get("ponte", false)) and not modifiche.has(h)

func edificio(h: String) -> bool:
	return tipo(h) in EDIFICI

func scoperto(h: String) -> bool:
	return tipo(h) in SCOPERTI

func bloccante(h: String) -> bool:
	return tipo(h) in BLOCCANTI

## Esagoni degli estremi del ponte: entrando da qui si è sul ponte.
func capi_ponte(h: String) -> Array[String]:
	var out: Array[String] = []
	if not ponte(h):
		return out
	for v in E.vicini(h):
		if tipo(v) == "road":
			out.append(v)
	return out

## Bunker (Missione 6): {esagono: {porta: esagono davanti alla porta, sfondata: bool}}. Tutti i lati sono feritoie.
var bunker: Dictionary = {}
## Purple Heart 493: i vagoni intatti del treno bloccano la vista come edifici di un piano.
var treno: Dictionary = {}
## Muri sfondati da un paragrafo (Purple Heart 642): coppie di esagoni il cui lato non fa più da muro.
var muri_sfondati: Array = []
## Silver Star 6.1: dirupi «impassabili», «ripidi» (un'azione per salire o scendere e controllo dell'appiglio)
## o «pendenza» (2 PM). Si entra solo accovacciati. Il valore lo dà la missione.
var dirupi := "ripidi"

func tipo_lato(a: String, b: String) -> String:
	if bunker.has(a) or bunker.has(b):
		var hb := a if bunker.has(a) else b
		var fuori := b if hb == a else a
		if bunker.has(fuori):
			return ""
		if str(bunker[hb].get("porta", "")) == fuori and bool(bunker[hb].get("sfondata", false)):
			return "door"
		return "window"
	var k := E.lato(a, b)
	for m in muri_sfondati:
		if (str(m[0]) == a and str(m[1]) == b) or (str(m[0]) == b and str(m[1]) == a):
			return ""
	if lati.has(k):
		return str(lati[k])
	# Muro: lato tra un edificio e un esagono che non fa parte dello stesso edificio.
	if edificio(a) != edificio(b):
		return "wall"
	return ""

func apertura(a: String, b: String) -> bool:
	return tipo_lato(a, b) in ["door", "window"]

## Costo in punti movimento per un soldato IN PIEDI che entra in b da a.
## Restituisce -1 se l’ingresso è vietato.
func costo_movimento(a: String, b: String) -> int:
	if not E.adiacenti(a, b):
		return -1
	var tl := tipo_lato(a, b)
	if tl == "wall":
		return -1
	if accessi.has(b) and not (a in accessi[b]):
		return -1
	if accessi.has(a) and not (b in accessi[a]):
		return -1
	if bunker.has(b) and str(bunker[b].get("porta", "")) != a:
		return -1
	if bunker.has(a) and str(bunker[a].get("porta", "")) != b:
		return -1
	var t := tipo(b)
	var c := 1
	if t in PIENI or (t == "water" and not acqua_ammessa):
		return -1
	if t == "cliff":
		if dirupi == "impassabili":
			return -1
		c = 2
	match t:
		"rough", "brush", "woods", "rubble", "ford", "beach":
			c = 2
		"stream":
			if fiume and not (ponte(b) and a in capi_ponte(b)) and not guado(b):
				return -1
			c = 1 if (ponte(b) and a in capi_ponte(b)) else 2
	if tl in ["door", "window"]:
		c += 1
	elif tl == "stonewall":
		c += 1
	elif tl == "crest":
		c += 1
	elif tl == "embankment" and quota(b) > quota(a):
		c += 1
	return c

## Il soldato accovacciato striscia di un solo esagono: vietato oltre i muri e nel ruscello (si entra solo in piedi).
func strisciare_possibile(a: String, b: String) -> bool:
	if costo_movimento(a, b) < 0:
		return false
	if tipo(b) == "stream" and not (ponte(b) and a in capi_ponte(b)):
		return false
	return true

# ------------------------------------------------------------------ linea di vista
func _interseca_segmenti(p1: Vector2, p2: Vector2, q1: Vector2, q2: Vector2) -> bool:
	var r := p2 - p1
	var s := q2 - q1
	var den := r.cross(s)
	if absf(den) < 1e-9:
		return false
	var t := (q1 - p1).cross(s) / den
	var u := (q1 - p1).cross(r) / den
	return t > 1e-6 and t < 1.0 - 1e-6 and u > 0.02 and u < 0.98

func _collineare_sovrapposto(p1: Vector2, p2: Vector2, q1: Vector2, q2: Vector2) -> bool:
	var r := p2 - p1
	if absf(r.cross(q1 - p1)) > 1e-4 * r.length() or absf(r.cross(q2 - p1)) > 1e-4 * r.length():
		return false
	var l2 := r.length_squared()
	var t1 := (q1 - p1).dot(r) / l2
	var t2 := (q2 - p1).dot(r) / l2
	return maxf(t1, t2) > 1e-6 and minf(t1, t2) < 1.0 - 1e-6

func _attraversa_esagono(p1: Vector2, p2: Vector2, h: String) -> bool:
	# Interno dell’esagono leggermente ristretto: chi lo sfiora lungo un lato non lo attraversa.
	var c := E.centro(h)
	# distanza del centro dal segmento
	var seg := p2 - p1
	var t := clampf((c - p1).dot(seg) / seg.length_squared(), 0.0, 1.0)
	var d := (p1 + seg * t).distance_to(c)
	if d > 1.0:
		return false
	if d < 0.86:
		return true
	var v := E.vertici(h, 0.995)
	for i in 6:
		if _interseca_segmenti(p1, p2, v[i], v[(i + 1) % 6]):
			return true
	return false

## Esagoni attraversati e lati incrociati dalla linea tra i centri di a e b.
func percorso_vista(a: String, b: String) -> Dictionary:
	var p1 := E.centro(a)
	var p2 := E.centro(b)
	var attraversati: Array[String] = []
	var lati_incrociati: Array[String] = []
	var bisecati: Array = []
	var seg := p2 - p1
	var l2 := seg.length_squared()
	var c0 := mini(E.colonna(a), E.colonna(b)) - 1
	var c1 := maxi(E.colonna(a), E.colonna(b)) + 1
	var r0 := mini(E.riga(a), E.riga(b)) - 1
	var r1 := maxi(E.riga(a), E.riga(b)) + 1
	var candidati: Array[String] = []
	for c in range(maxi(c0, 0), mini(c1, E.COLONNE - 1) + 1):
		for r in range(maxi(r0, 1), mini(r1, E.RIGHE) + 1):
			var h := E.da(c, r)
			var cc := E.centro(h)
			var t := clampf((cc - p1).dot(seg) / l2, 0.0, 1.0)
			var d := (p1 + seg * t).distance_to(cc)
			if d > 1.05:
				continue
			candidati.append(h)
			if h != a and h != b and _attraversa_esagono(p1, p2, h):
				attraversati.append(h)
	var visti := {}
	for h in candidati:
		for d in 6:
			var n := E.vicino(h, d)
			if n == "":
				continue
			var k := E.lato(h, n)
			if visti.has(k):
				continue
			visti[k] = true
			var s := E.segmento_lato(h, d)
			if _interseca_segmenti(p1, p2, s[0], s[1]):
				lati_incrociati.append(k)
			elif h != a and h != b and n != a and n != b and _collineare_sovrapposto(p1, p2, s[0], s[1]):
				bisecati.append([h, n])
	return {"esagoni": attraversati, "lati": lati_incrociati, "bisecati": bisecati}

func _blocca_esagono(h: String, a: String, b: String, qa: int, qb: int) -> String:
	if tipo(h) == "cliff":
		return ""  # Silver Star 6.1: i dirupi non bloccano mai la vista
	var qh := quota_blocco(h)
	var basso := mini(qa, qb)
	var alto := maxi(qa, qb)
	if qh > alto:
		return "il terreno in %s è più alto di entrambi" % h
	if qh < basso:
		return ""
	if bloccante(h):
		if qa == qb:
			if qh >= qa:
				return "%s (%s) blocca la vista" % [NOMI.get(tipo(h), tipo(h)), h]
		else:
			if (E.adiacenti(h, a) and qh >= qa) or (E.adiacenti(h, b) and qh >= qb):
				return "%s (%s) adiacente blocca la vista" % [NOMI.get(tipo(h), tipo(h)), h]
	elif edificio(h) or tipo(h) in PIENI or treno.has(h):
		if qa == qb:
			return ("il treno in %s blocca la vista" % h) if treno.has(h) else ("l’edificio in %s blocca la vista" % h)
		var basso_h := a if qa < qb else b
		var alto_h := b if qa < qb else a
		if E.distanza(h, basso_h) <= E.distanza(h, alto_h):
			return "l’edificio in %s blocca la vista" % h
	return ""

## Lato dell’esagono h attraversato dalla linea verso l’altro estremo (per edifici).
func _lato_di_uscita(h: String, altro: String) -> Array[String]:
	var p1 := E.centro(h)
	var p2 := E.centro(altro)
	var out: Array[String] = []
	for d in 6:
		var n := E.vicino(h, d)
		if n == "":
			continue
		var s := E.segmento_lato(h, d)
		var r := p2 - p1
		var den := r.cross(s[1] - s[0])
		if absf(den) < 1e-9:
			continue
		var t := (s[0] - p1).cross(s[1] - s[0]) / den
		var u := (s[0] - p1).cross(r) / den
		if t > 0.0 and u >= -0.01 and u <= 1.01:
			out.append(n)
	return out

## Verifica la vista da/verso un soldato in un edificio (regola 8/2, edifici).
func _vista_edificio(h: String, altro: String, postura_h: String, postura_altro: String) -> String:
	if not edificio(h):
		return ""
	if edificio(altro) and E.adiacenti(h, altro) and tipo_lato(h, altro) == "":
		return ""  # stesso edificio, esagoni interni contigui
	var uscite := _lato_di_uscita(h, altro)
	var ok := false
	for n in uscite:
		var tl := tipo_lato(h, n)
		if tl == "door":
			ok = true
		elif tl == "window":
			if postura_h == "prone":
				continue
			if postura_h == "crouching" and n == altro and postura_altro in ["crouching", "prone"]:
				continue
			ok = true
		elif tl == "" and edificio(n):
			ok = true
	if not ok:
		return "i muri di %s impediscono la vista" % h
	return ""

## Linea di vista tra due esagoni con le posture degli osservatori. Restituisce {ok, motivo}.
func vista(a: String, b: String, postura_a := "standing", postura_b := "standing", piano_a := 0, piano_b := 0) -> Dictionary:
	if a == "" or b == "" or not E.valido(a) or not E.valido(b):
		return {"ok": false, "motivo": "fuori mappa"}
	if a == b:
		if piano_a != piano_b:
			return {"ok": false, "motivo": "sono su piani diversi"}
		return {"ok": true, "motivo": ""}
	if limite_vista > 0 and E.distanza(a, b) > limite_vista and not illuminati.has(b):
		return {"ok": false, "motivo": "oltre la visibilità (%d esagoni)" % limite_vista}
	var chiave := "%s>%s>%s>%s>%d>%d" % [a, b, postura_a, postura_b, piano_a, piano_b]
	if _cache_los.has(chiave):
		return _cache_los[chiave]
	var r := _calcola_vista(a, b, postura_a, postura_b, piano_a, piano_b)
	_cache_los[chiave] = r
	return r

func _calcola_vista(a: String, b: String, postura_a: String, postura_b: String, piano_a := 0, piano_b := 0) -> Dictionary:
	# Dal piano superiore (la cella campanaria) si vede da tutti i lati: niente muri.
	var m := _vista_edificio(a, b, postura_a, postura_b) if piano_a == 0 else ""
	if m != "":
		return {"ok": false, "motivo": m, "dove": a}
	if piano_b == 0:
		m = _vista_edificio(b, a, postura_b, postura_a)
	if m != "":
		return {"ok": false, "motivo": m, "dove": b}
	if E.adiacenti(a, b):
		var tl := tipo_lato(a, b)
		if tl == "stonewall" and (postura_a == "prone" or postura_b == "prone"):
			return {"ok": false, "motivo": "un muretto copre il soldato a terra", "dove": E.lato(a, b)}
		if tl == "crest":
			return {"ok": false, "motivo": "una cresta separa i due esagoni", "dove": E.lato(a, b)}
		return {"ok": true, "motivo": ""}
	var p := percorso_vista(a, b)
	var qa := quota(a) + piano_a
	var qb := quota(b) + piano_b
	for h in p.esagoni:
		var mot := _blocca_esagono(h, a, b, qa, qb)
		if mot != "":
			return {"ok": false, "motivo": mot, "dove": h}
	for coppia in p.bisecati:
		var m1 := _blocca_esagono(coppia[0], a, b, qa, qb)
		var m2 := _blocca_esagono(coppia[1], a, b, qa, qb)
		if m1 != "" and m2 != "":
			return {"ok": false, "motivo": m1, "dove": coppia[0]}
	for k in p.lati:
		var tl := str(lati.get(k, ""))
		if tl == "stonewall":
			var pp: PackedStringArray = k.split("|")
			if (a in pp and postura_a == "prone") or (b in pp and postura_b == "prone"):
				return {"ok": false, "motivo": "un muretto copre il soldato a terra", "dove": k}
		if tl == "crest":
			return {"ok": false, "motivo": "una cresta blocca la vista", "dove": k}
		if tl == "embankment" and qa != qb:
			var parti: PackedStringArray = k.split("|")
			var livello := maxi(quota(parti[0]), quota(parti[1]))
			var alto_h := a if qa > qb else b
			if livello > mini(qa, qb) and not (alto_h in [parti[0], parti[1]]):
				return {"ok": false, "motivo": "una scarpata blocca la vista", "dove": k}
	return {"ok": true, "motivo": ""}

## Guadi rivelati dai paragrafi (Missione 5).
var guadi: Dictionary = {}

func guado(h: String) -> bool:
	return guadi.has(h)

## Limite di visibilità (nebbia, notte): 0 = nessun limite.
var limite_vista := 0
## Esagoni illuminati da un razzo (notte): si vedono anche oltre il limite di visibilità.
var illuminati: Dictionary = {}
## Fiume: il corso d’acqua si attraversa solo sui ponti (Missioni 3, 4, 5, 6, 8).
var fiume := false
## Acqua aperta (mare): vietata salvo indicazione della missione o di un paragrafo.
var acqua_ammessa := false
## Esagoni in cui si entra (e da cui si esce) solo da certi vicini: {esagono: [vicini]} (diga della Missione 15).
var accessi: Dictionary = {}

func vede(a: String, b: String, postura_a := "standing", postura_b := "standing", piano_a := 0, piano_b := 0) -> bool:
	return bool(vista(a, b, postura_a, postura_b, piano_a, piano_b).ok)
