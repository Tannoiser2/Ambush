# Move Out! (missioni 9–12): stato dei lavori

Richiesta di Stefano (23/11): «Puoi fare gli scenari della prima espansione?». Pubblicare solo quando lo dice.

## Fonti (dal modulo TTS in ~/Desktop/Ludoteca/Ambush/Mods)
- Libretto regole + paragrafi Move Out!: PDF 9AA9CB05…; testo anche nel foglio Excel (AMBPARAGRAPHS, «Move out»).
  Testo inglese: `tools/paragrafi_mo_en.json` (371 paragrafi 400–1000). Manca 835 (non stampato: usare 833).
  ATTENZIONE: i numeri 400–999 si sovrappongono a quelli del gioco base → spazio separato («mo:NNN»).
- Carte tedesche GE11–57 + mezzi US01/02/05/06 (foglio 505A94…png, 10×7, indice = CardID−1600):
  `tools/carte_moveout.json` (OCR + correzioni a occhio). Colonne con chiavi «1,2,4», «3,5», «1-2», speciali A/L/S/Y/Z.
  Carri: `equipaggio` {crew: IN PC WS DS par[4]} con `gruppi` del dado. GE51/53 un turno, assistono 50/52.
- Carte Condizione M9–M12: `tools/carte_excel.json` (Mov_M9_C1…; M10 ora estratta con xl_carte.py corretto).
- Regole delle missioni: pagine 4–5 del libretto (vedi /home/claude/moveout/mo.txt, testo -layout).

## Paragrafi per missione (raggiungibili dalle carte)
M9: 75 di missione + 59 d’azione · M10: 5 + 92 · M11: 31 + 18 · M12: 78 + 42.
Ordine scelto: M11, M10, M12, M9.

## Regole speciali
- M9 «The Dawn's Early Light»: mappa A (C1, Round continui, 14 tedeschi schierati, artiglieria US 2 colpi/turno IN 3
  con dispersione) poi mappa B (C2+, ingresso da nord Y1–Y19, top = ovest). Ruscello attraversabile.
  NB: nel libretto i testi di M9 e M10 sono mescolati nelle colonne: rileggere bene.
- M10 «Assault to Kill»: …
- M11 «The Fog of War»: mappa A, una sentinella in Y8, gli altri dormono fuori mappa (entrano da Y8 dopo 2 o 4 azioni,
  411/414), paracadutisti (409), 30? PV → controllare. Vista notturna?
- M12 «Through the Eye of the Needle»: mappa A, nord in alto, ingresso Q1–W1, ponte M12 distrutto, fiume solo dai ponti,
  vista 4 esagoni, A libero, B + 3 a caso prigionieri, 19 PV, 5 PV per prigioniero liberato uscito.
- Mezzi americani (US01 jeep, US02/US05 Sherman, US06 Claude): si muovono come i tedeschi con le carte Condizione.

## Piano tecnico
1. Spazio paragrafi «mo:»: `partita.chiave_par(n)` usa il prefisso se `missione.libro == "mo"`.
2. Azioni tedesche Move Out!: `scripts/motore/tedeschi_mo.gd` (esegui per numero), chiamato da `tedeschi.esegui`.
3. `tools/costruisci_missioni.py`: MISSIONI[9..12] con `libro: "mo"` e tedeschi da carte_moveout.json.
4. `tedeschi.colonna`: chiavi con virgole («1,2,4»).

## Stato (23 novembre 2026)
- Infrastruttura fatta: `libro: "mo"` → `partita.paragrafi` = base + data/paragrafi_mo.json (i numeri MO sostituiscono
  quelli base). Regole e operazioni MO in `scripts/motore/missioni_mo.gd`, azioni tedesche MO in
  `scripts/motore/tedeschi_mo.gd`. Builder: `tools/costruisci_moveout.py` (+ `tools/paragrafi_moNN.py`).
- M11 FATTA: sentinella, 409 paracadutisti con deriva/atterraggio (423/425), 411/414 risveglio con attese fuori
  mappa, C3 quando entra l’ultimo, 450→452/454/456/457 (463) →460, ghiaccio 431, neve 435, 441, 444, 447, 449,
  reazione Z (477, anche nei movimenti rossi), uscita ovest +2 PV. Test: tests/missione11.gd, simula 11, fuzzer UI.
  Limiti: −2 al tiro contro chi è prono nella neve non applicato; 36 movimenti rossi del foglio Excel scartati
  perché non adiacenti (il tedesco resta fermo).
- Colonne con virgole: non servono per M11; da fare per M9/M10/M12 se compaiono.
- M10 FATTA: C1 sulla mappa A con i mortai (unità «MOR» del giocatore, IN 3, due colpi per turno, diagrammi di
  dispersione), 14 tedeschi sulla riga 19 con 2 turni e vantaggio; fine C1 quando nessun tedesco attivo in mappa →
  `partita.cambia_mappa("B")` (anche nel salvataggio: `s.mappa`), squadra da Y1–Y19; 871 → 875…888 riattivano gli usciti;
  873 colpo pesante a caso; PV solo per perdite inflitte (pv_eliminato, pv_cattura ufficiali, pv_distrutto carri) e
  malus per uscite dal bordo nord e per chi resta in mappa a fine missione. Carri MO convertiti nel formato «carro»;
  azioni 919–931, 968–973 in tedeschi_mo.esegui_carro. Limiti: 893 lo Sherman lo comanda il giocatore (come in M8);
  980 senza piani degli edifici.
- M12 FATTA: prigionieri iniziali (B + 3 a caso, stato «dorme», senz’armi), Claude (unità J, pistola + coltello
  `knife` in tabelle), chiatta (modello «chiatta», canoa da 10, non si buca) in M12 dopo il 433, uscita da O19 → 465
  mappa B in A6; sentinella 11 (terne di paragrafi), villaggio (647–681), 682 → 487 galleria (G13 + linea H12–R7,
  invisibili ai tedeschi, solo paragrafi T 976/977, botole N9/R7), 687–690 generale SS, 692 prigionieri legati
  (slegare = un’azione), faro 944–948, partigiano 947, 949/694. Fine: dalla C3 quando l’ultimo esce da A1–A19 sulla
  mappa B; +5 PV per compagno liberato uscito; incapacitati della C1 senza malus.
  Limiti: 474 si sceglie sempre di aprire il fuoco; piani degli edifici non rappresentati; filo spinato (497/600/604)
  non raggiungibile dalle carte e non implementato.
- PIANI DEGLI EDIFICI (tutte le missioni): l’unico edificio a due piani di Ambush! e Move Out! è il campanile di S13
  sulla mappa B (`mappa_b.json` «campanile» → `terreno.torri`). Campo `piano` delle unità (0/1, `partita.piano(x)`):
  linea di vista dal piano superiore a quota +1 e senza muri; il campanile blocca le linee di livello 2; tra i due piani
  non ci si vede né ci si spara né ci si assalta; granate su/giù come esagono adiacente, esplodono su un piano solo;
  scale: 1 PM in piedi nei Round, libere nelle Operazioni (`cambia_piano`); i tedeschi scendono pagando 1 PM.
  Paragrafi: base 069/496/471/477/636 (`al_piano`), 265 e MO 980 (`scala_tedesco`), MO 651/652/898, 969, faro 948.
  Test: tests/piani.gd.
- M9 FATTA: razzi illuminanti (400/408/413/419 → fuoco nascosto 405/410/417/418 → C2), sentinelle 20/40/41
  (terne → C3), filo spinato (497/600/604: +1 PM e proni nei Round, 0 = ferito uscendo, la carica lo apre), casa
  che crolla (601), tedesco 21, bunker S17 e W15 (6 PV, già nel motore), Jagdpanther immobile in U16 (GE12, carro
  con «immobile», squarcio 668 → l’equipaggio si arrende), alba 874 (vista 10, C4), pieno giorno 883 (C5), radio portata
  da A (25% di rompersi se ferito), 885 colonna chiamabile con la radio (scelta) o 889 obbligata, colonna 887 =
  Sherman Z + jeep con J e K comandati dal giocatore, +5 PV per mezzo uscito da Y8, contrattacco 892 coi Panzerfaust
  (823–827 anche come riferimenti di movimento), Panzerbüchse (806/807/809), azioni MO 803–821, 901–904, 932–933.
  Limiti: la colonna la comanda il giocatore; «assiste» dei Gioventù hitleriana non gestito; razzo senza segnalino 2D.

# Purple Heart (missioni 13–18)

## Dati
- Carte Condizione: OCR delle 26 carte del mod TTS (`tools/letture/m13_c1.json`…), riferimenti rossi riletti
  (`/home/claude/strumenti/rossi2.py`) e controllati a vista; la carta 6 della missione 18 è trascritta a mano
  (correzioni in `tools/correzioni_carte.json`). Uscita: `data/carte/missione13..18.json`.
- Paragrafi inglesi: `tools/paragrafi_ph_en.json` (OCR del libretto; mancano per scelta del libretto 636, 637, 647…).
- Carte tedesche e dei mezzi: `tools/carte_ph.json` (tutte le 60: GE04–GE69 e US01–US05), costruito da
  `tools/carte_ph_da_programma.py` unendo il database del programma d’aiuto «ePurpleHeart» (Purple_Heart.zip, FileMaker 5,
  letto con `tools/fm5.py`), il foglio del mod TTS (`tools/carte_ph_foglio.json`, OCR verificato) e le correzioni a vista
  dal foglio stampato bgg9583.pdf (PM, guida dei mezzi, carte con dati incompleti nel database).
- Le carte Condizione sono anche allineate ai dati del programma (`tools/carte_ph_programma.json`,
  `tools/allinea_carte_ph.py`, 77 correzioni). Testo dei paragrafi del programma: `tools/paragrafi_ph_programma.json`.
- Mappe: `tools/prepara_mappe_ph.py` (immagini nel reticolo del gioco, anche realistiche) e `tools/costruisci_mappe_ph.py`
  (terreno: `tools/terreno_c.json`, `terreno_d.json`, `terreno_e.json`, colore + correzioni a vista).
  Mappe del gioco: `C`, `AD` (A + mezza D, base navale), `BE` (B + mezza E, città). Muretti di pietra, scarpate e creste
  di C, D, E non sono ancora trascritti; i lati degli edifici sono tutti finestre.
- Nuovi terreni: acqua (vietata), spiaggia (2 PM), banchina, base dei sottomarini, serbatoi e monumento (pieni, bloccano la
  vista), vigna (come copertura, vietata ai mezzi a ruote: per ora solo costo 2 per i mezzi); muretto di pietra come lato
  («stonewall»: +1 PM, copre il soldato prono).

## Motore
- `missione.libro == "ph"`: si caricano `data/paragrafi_ph.json` (costruito da `tools/costruisci_ph.py` con i file
  `tools/paragrafi_ph<n>.py`), `scripts/motore/missioni_ph.gd` (op, test, agganci) e `scripts/motore/tedeschi_ph.gd`
  (paragrafi d’azione propri di Purple Heart).

## Missione 13 «Dispersi» (mappa A, poi A + mezza D = lettera «AD»)
- Lancio (regola atterraggio_ph): controllo automatico all’avvio, −2 PV per ogni soldato perso; nord-ovest del fiume
  tracciato in s.ph.nw_fiume (571 → 589).
- Condizione 1: sentinella 61 con due cani (pseudo-carte 91/92, colonna unica 391): 2 turni, corsa di 6 esagoni, attacco
  a dado (panico/ferito/incapacitato); 649 rianima un cane una volta.
- 495 → mappa AD: faro E11 (ruota in senso orario, illumina il cono di 120° in vista), antenna U14 (895: −10 PV),
  cannoni costieri W12/X12 (554/682 → 672: carica da demolizione nel deposito munizioni, +4 PV).
- Deposito della marina (607/526): esplosivi al plastico (2 a testa) — nei Round saltano all’inizio del secondo Round,
  nelle Operazioni quando nessun americano è entro un esagono; +2 PV per esagono di edificio, 616 per il deposito,
  725 per i serbatoi (incendio che illumina).
- Mezzi: 67/68 motosiluranti (modello eboat, solo acqua), 69 Panzer IV; 662 cattura della motosilurante; auto comando
  (713) e scialuppa (718, +10 PV uscendo a ovest; parte già sulla spiaggia in I18).
- Lancio: niente fucili semiautomatici (diventano carabine) né mitragliatrici medie; ognuno si lancia con una casella d’armi;
  bazooka, BAR, cariche e razzi vanno nella cassa (4 caselle, 8 scatole), che atterra con il suo dado (fiume = persa, 9 =
  persa); il contenuto e le armi degli incapacitati vanno a chi ha caselle libere, prima al proprietario.
- Cani (391): −3 a chi spara a un cane, niente panico; la sentinella 61 (403/411) fugge e sparisce nel primo esagono fuori
  vista. 648 (3–4): la sentinella uscita con un movimento evasivo torna al piano superiore del faro E11 (torri E11 sulla
  mappa AD) in reazione A fissa (reazione_fissa).
- Faro: «Spara al faro» (tiro mirato +1, penetrazione leggera o più = spento; ph.spegni_faro) oltre all’esplosivo.
- Fuori di testa (scripts/motore/berserk_ph.gd): 655 tedesco e 689 americano (2 turni, niente panico, +2 nell’assalto, tiro
  rapido e corsa verso il nemico; l’americano agisce da solo in turni_automatici e si ferma con «Placca» o entrando nel suo
  esagono: 0–7 placcato, poi 3–9 torna in sé).
- Scialuppa (718, modello scialuppa): rovesciata in I14, «Porta la scialuppa» con quattro uomini in piedi (2 esagoni per
  turno, nei Round consuma i loro turni), si vara da spiaggia o banchina, si rema di 2 esagoni in due (nei Round il secondo
  rematore spende il turno), a bordo accovacciati in copertura e solo armi personali; un tiro tedesco mancato controlla la
  penetrazione (leggera = un ferito, di più = affonda e annegano tutti).
- Il bot delle simulazioni non usa gli esplosivi: perde sempre, ma serve a cercare errori (0 in 20 partite).

## Missione 17 «Sul filo del rasoio» (mappe B + E, in alto è ovest)
- Avvio (regola fine_ponti_17): macerie negli edifici a ovest del fiume, 5 cariche gratis; ponti G11 (legno), J11 e R10
  (pietra, regola ponti_pietra). Niente PV per le attivazioni (pv 0 nel costruttore).
- Ponti (regola ponti_timer): si scende sotto il ponte (2 PM, sotto_ponte), si piazzano le cariche (1 legno, 2 pietra), poi
  «Spoletta: salta tra N turni» (1–4 turni, all’inizio del turno indicato) o, nelle Operazioni, «Innesca». Sotto il ponte: si è
  visti come accovacciati sul ponte, al tiro si conta come in un interno (scoperto se sotto lo stesso ponte), dal ponte dello
  stesso esagono lo vede solo chi è in piedi; ferito o in panico cade nel fiume se il dado supera la IN. Il 759 fa gettare una
  carica al tedesco sul ponte. Cecchino 50 al piano superiore di X14.
- Treno (471/486, s.ph.treno): locomotiva + 3 vagoni + cisterna su BINARIO_BE (Y5 → A13), 6 esagoni nella casella tedesca di
  ciascuno dei due turni (ph.casella_treno, secondo il vantaggio); blocca la vista (terreno.treno) e non ci si entra; travolge
  chi non supera il controllo di percezione. Deraglia (506 con lo scivolamento dei vagoni: est/sud-est/sud-ovest, fino a 3
  esagoni, ponti colpiti, soldati travolti) sul ponte distrutto, sul binario interrotto (503: carica con la spoletta o
  lanciata) o colpito dal bazooka (504: locomotiva con penetrazione pesante, vagoni con media); vagoni rovesciati: 595.
- Motocicletta 48/49 (559) e auto comando 52/53 (566) con colonna_ph senza reazione W; corriere SS 53: fuori combattimento
  lascia la borsa sigillata (oggetto documenti con par 652: +5 PV a chi la raccoglie).
- Paragrafi d’azione di Purple Heart diversi dal gioco base (341–363, 624–661, 710–785, 804, 834, 846–919): in
  tedeschi_ph.esegui. Il 23 non ha colonne di Condizione: assiste la mitragliatrice del 22, poi reazione X, un turno per Round.
- Fine (Condizioni 3–4): 1. niente tedeschi attivi e tutti i ponti minati o distrutti (o finite le cariche): tutti e tre
  valgono 10 PV; 2. ponti distrutti e nessuna linea di vista; 3. nessun americano attivo. +1 PV per tedesco fuori combattimento.
- Correzioni: la carta C4 rimandava a 634 (evento del faro della Missione 13): sostituito con 639; nel 649 della Missione 13
  il rimando corretto è 485 (non 486, che è il treno).

## Missione 14 «Ricognizione in forze» (mappa C, in alto è ovest)
- Ingresso in Y7 sulle due jeep (regola jeep_caricate: vjeep1/vjeep2, quattro uomini ciascuna); radio portata dal
  sergente A (regola radio_portata_ph: presidiata finché A è attivo in mappa).
- Condizione 1: 618 (radio, messaggio diverso a ogni lettura), mine (539), trappole (581), relitti, 331 (massacro della
  squadra 2, macerie in J8); 340/684 → 348/690/355 → 541/562 (superstiti J e K incapacitati, op superstiti: +2 PV se
  trascinati fuori) → 362/368 (ripiegamento: +2 PV per soldato uscito dal bordo nord Y1–Y19; anche trascinando) e
  Condizione 2.
- Condizione 2: artiglieria (383 a due dadi, 544, 592, 555 con dispersione semplificata attorno a K9), 378 (ponte S9).
- Condizione 3: 398 → 17/35 in U19; eventi 462/467/476 → 438 (40–42), 445 (Panzer IV 43), 453 (44–45), 575.
- Carta C3: W18 rimandava a 449 (paragrafo della Missione 16): corretto in 499 (reazione L) nel costruttore.
- Paragrafi dei carri di Purple Heart (900–911, 921–929) riscritti in tedeschi_ph.esegui_carro: sono diversi da quelli
  del gioco base (valgono anche per il Panzer IV della Missione 13). 909: «a est del fiume» = riga più alta del ruscello.
- 555: diagramma della dispersione dell’artiglieria (pagina 31 del libretto, uguale a quello di Move Out!: mo.dispersione).
- Mitragliatrice media montata (regola mg_jeep_opzionale): scelta nello schieramento, prende il posto del BAR di G (niente
  acquisto dell’equipaggiamento); la spara solo il passeggero 1 (mg.solo_passeggero1), la assistono gli altri passeggeri.
- Radio (regola 5 del libretto): se il sergente che la porta è ferito, incapacitato o ucciso, con 25 o meno la radio è distrutta.

## Missione 15 «Ritorno a casa» (mappa C, in alto è ovest)
- Avvio (regola diga): letto N6–Y15 asciutto = copertura (s.modifiche "cover", S9 resta ponte), diga N5 "clear" con
  terreno.accessi {N5: [O5, M6]}; tabella delle munizioni consumate (regola munizioni_consumate) tirata in automatico.
- Condizione 1: relitti (s.punti), caduti da perquisire (leggi_entrando + bottino a terra), 491 → 498/505; 505 annota la
  collina: un americano su quota 4 → 519 → 532 (Condizione 2, chiuse 479) o 550 (Condizione 3).
- Chiuse (azione «Apri le chiuse»): 4 azioni nei Round, un controllo eventi nelle Operazioni → 565: piena di 4 esagoni
  all’inizio di ciascuno dei due turni del Round (partita._avvia_turni → ph.inizio_turno), allaga (water), travolge, crolla il ponte S9;
  i Round restano obbligati finché la piena è in mappa; uscita → 542 (Condizione 4, +5 PV).
- Colonna (593/598, op colonna_ph): motociclette (modello moto: 7 lento, 12 veloce, due posti, tabella dei colpi della pagina 30), Kübelwagen 8–11, auto comando
  16, 12, 14, 15; reazione W (613 autisti, 626 passeggeri, 620 scendono); primo turno 814/840; a bordo ignorano
  l’autoconservazione (ignora_s_veicolo). 598 arriva al secondo Round al posto del controllo eventi o prima se 4 e 6 sono
  fuori combattimento. 698/709: −5/−3 PV per tedesco uscito, fine quando non ci sono tedeschi attivi in mappa, niente PV
  persi per gli incapacitati. Feldmaresciallo 12: cattura +15 PV; guardie 14/15 con 635/640/650/665/680.
- Investimento dei soldati (17/12, veicoli.investimento): vale per tutti i mezzi; la motocicletta (600) dopo aver investito
  fa un controllo d’incidente da auto con −2. Il 599 (Jagdpanther da servire) non è raggiungibile in questa missione: è
  gestito nella Missione 18.

## Missione 16 «In guardia» (mappa C)
- Schieramento: almeno due soldati entro 10 esagoni da ogni angolo, nessuno nel deposito (U15, U16, V12–V15, W13–W15).
- Battelli d’assalto (432): s.ph.barche; i tedeschi a bordo hanno `barca`; 522 muove il battello (lento 4, veloce 6) seguendo
  i paragrafi «sbarca/il battello entra»; 531/538 fanno sbarcare. Non gestiti: −2 al tiro dal battello, colpi al battello.
- Esplosivi (619): il commando fermo piazza un esplosivo (lato 2); il giocatore lo disinnesca in due azioni (+2 PV);
  638/651/660/669/679 per le esplosioni a tempo; deposito (414): ogni esplosione nel deposito e i tiri americani mancati
  (0–3) fanno saltare il carburante; fine: +1 PV per esagono intatto, −2 per esagono distrutto.
- «Al prossimo Round» (al_prossimo_round): l’arrivo del secondo gruppo; «secondo turno del Round 1» è approssimato col Round 2.
- Due jeep (regola jeep_n), regola «in allerta» (in_comando: Round 1 chi è consapevole, Round 2 tutti consapevoli e in
  comando), soldato J (501, carta US 04: in V12, consapevole e in comando nel Round 1).
- Camion del carburante (717, carta US 05, modello camion 4/8, tabella dei colpi della pagina 30): uno alla volta (T1–T3),
  «Carica il carburante» in U14 (4 azioni; nelle Operazioni un controllo eventi), esce da A3 (+2 PV carico), fuori uso −2 PV,
  +1 PV se a fine missione un camion carico è in mappa; nessuno sale, l’autista non scende.
- Battelli (432): −2 a chi spara dal battello, chi è a bordo conta accovacciato allo scoperto; un tiro americano mancato
  colpisce il battello con un dispari (leggera = affonda all’inizio del Round seguente, media/pesante = distrutto con gli
  occupanti); il bazooka spara al battello (mezzo piccolo allo scoperto) e lo affonda; gli occupanti a riva nell’esagono di
  sbarco della carta. Deposito in fiamme (414.2): chi ci entra fa un controllo di percezione (muore o passa oltre prono).

## Missione 18 «Il mattino dopo» (mappe B + E, in alto è est)
- Avvio (regola missione_18, scripts/motore/missione18_ph.gd = ph.m18): squadra in K15, un soldato ferito a caso, radio
  portata dal sergente A (radio_portata_ph), munizioni consumate (ph.munizioni_consumate), macerie B11–P18, guadi I11, O10,
  V11 (s.guadi; regola guadi_veicoli: i mezzi li passano con 3 PM; il fiume senza guado ferma i mezzi). «A est del fiume» =
  righe sopra il fiume (regola est_in_alto, vale anche per 909/914).
- Condizione 1: 507 fa partire i Round senza tedeschi (tutti consapevoli) e al Round 2, al posto degli eventi, il 512: Panzer
  57–60 fuori mappa accanto ad A5 (fuori_mappa_ph: non si vedono e non vedono; entrano al primo turno pagando l’esagono,
  veic.mp_ingresso). 699/705 → 714/719/724/730 (carri in mappa, tutti consapevoli). 642/691: Kübelwagen distrutta con
  l’ufficiale (653, +2 PV; scelte: sigaretta 663 → PC → 677 Luger / 673 esplosione; rifiuto 677; resa = fine). 642 sfonda
  il muro D16/E17 (terreno.muri_sfondati). 574/621 → 585 → 599 Jagdpanther da servire: due soldati salgono («Sali sul
  Jagdpanther»), cannone (4 colpi, scarico, si carica con «Carica il cannone») e mitragliatrice di scafo con abilità −1,
  solo verso est (60°), servono due serventi; il Jagdpanther non è mai un bersaglio (vede_unita). s8: 26 paragrafi
  (tools/caduti_ph18.json) con semicingolato, tedeschi caduti da perquisire (c18: fucile + caricatore, granata 0–4) e il
  310; s.da_leggere accetta più paragrafi separati da virgola.
- Condizioni 2–4: 749/583/703/755 (granatieri 19, 25–27, 33, 34 con Panzerfaust: 806/819/831/836/837/841, 843–854 secondo
  27 e 34, 861 reazione A che recupera l’arma di un caduto in tre turni, 882–892 reazione B per Condizione); 762 tre Sherman
  (carte US 01–03 in missione.carri_us) fuori mappa accanto a B19/F19/K19/N19/R19 (ingresso scelto dal giocatore con il
  pulsante «Sherman AA: entra da …»), guidati dai paragrafi 939–969 (turni_sherman in _flusso, all’inizio della casella
  americana; numero d’azione tedesco corrente e controlli di paragrafo come i soldati, regola 2/1 del libretto) finché il 318 (312 con la radio presidiata) non li mette ai tuoi ordini; i Round
  restano obbligati finché uno Sherman guidato è in gioco. 981: un’arma tedesca finisce le munizioni (reazione A se non ne
  restano, il Panzerfaust no). Panzer IV: 909/914/917/921/932/934/935/937.
- Decisione (306/990 dopo 301/986): all’inizio del Round seguente, al posto degli eventi, la pausa di inizio Round
  mostra «Tieni la posizione (992)» e «Ripiega verso ovest (994)» e non si prosegue senza scegliere. 992: Condizione 5,
  36 PV, +1 PV per americano (soldato o mezzo) a est del fiume, fine senza tedeschi attivi, niente perdite per gli
  incapacitati. 994: Condizione 6, 30 PV, uscita dal bordo ovest A19–Y19 (+2 PV, −2 per tedesco), fine senza americani.
- Test: tests/missione18.gd, simula 18, tests/visivi/missione18_ui.gd.


## Silver Star — Missione 19 «Fradici» (mappa F con mezza H = «FH», in alto è ovest)
- Dati: `tools/costruisci_ss.py` → `data/missione19.json` (libro «ss», carte tedesche GE10–15, 51–54, 60–61, 70–71
  rilette a mano) e `data/paragrafi_ss.json` (paragrafi da `tools/paragrafi_ss19.py`; le azioni 800–869 restano
  quelle base). Carte Condizione: `tools/carte_ss_trascritte.py` → `data/carte/missione19.json`.
- Motore: `scripts/motore/missioni_ss.gd` (p.ss) e `tedeschi_ss.gd`. Agganci in partita.gd: op/test, vista
  (sott’acqua solo esagono e adiacenti), tiro (−4 ai nuotatori, in acqua solo rapido, niente bazooka), costo
  (2 PM per esagono d’acqua), postura (in piedi = superficie, prono = sott’acqua, gratis), assalto (coltello +1,
  max +2), esplosioni (carica/granata sulle chiatte e sulle barche), fine Round (esplosivi a tempo), fine (789).
- Canoe: 2 (regola «canoe»), sommozzatori E–H aggrappati come occupanti in più (`aggrappato`) fino al 787.
  Chiatte = veicoli «chiatta» `chiatta_ss` (3 PV). Barche di guardia 60/61 = tedeschi `barca_ss` con punti
  equipaggio (`turno_barca`, paragrafi 911–918 semplificati). Camion `camion_ss` con i tedeschi 10–15 (reazione T).
- Regole complete (prima semplificate): impermeabilizzazione delle armi (bottoni «Impermeabilizza», «Togli la protezione»,
  «Pulisci l’arma»; sott’acqua un’arma non protetta e un’arma ancora protetta che spara si inceppano con 25 o meno); bazooka
  sulla chiatta con la base per distanza, il modificatore del bersaglio grande allo scoperto, WS, ferito e il controllo del
  colpo a vuoto; granata nella barca di guardia secondo il 674 (lancio diretto dentro, disperso: dado dispari dentro, pari in
  acqua; −3 a lanciare da fuori).
- Test `tests/missione19.gd`, `simula.gd -- 4 1 19`, scatti `tests/visivi/missione19_ui.gd`.

## Silver Star — Missione 20 «Facile come bere un bicchier d’acqua» (mappa F, in alto è nord)
- Carte Condizione 1–3 trascritte a vista dalle scansioni del mod TTS (`tools/carte_ss_trascritte.py`); i riferimenti
  «T 358», «T 794» diventano `T:358`/`T:794` e valgono solo per chi è nella galleria (`missione20_ss.riferimento_t`).
- Libretto: `tools/paragrafi_ss_testo.py` ora riconosce i paragrafi T, i rimandi «See» spezzati a capo, due numeri sbagliati
  di fila e il 655 finito dentro il 654. Le tabelle a due colonne perse dall’OCR (139, 462, 466, 549, 791) rilette dalle pagine.
- I paragrafi SS sono ora per missione: `data/paragrafi_ss19.json`, `data/paragrafi_ss20.json` (`tools/paragrafi_ss20.py`).
- Motore: `scripts/motore/missione20_ss.gd` (p.ss.m20). Convoglio `vjeep` (mitragliatrice al passeggero 1, 6 caricatori) e
  `vcamion1–3` (posti 2, 1 carico); nelle Operazioni gli altri mezzi seguono in fila quello mosso; niente discesa prima di un
  avvistamento; aggrapparsi ai camion (`esterno_ss`, solo rapido −2, il ferito cade); carichi e trasbordo (2 eventi / 4
  azioni), solo piano con 3 carichi; blocchi stradali (`s.blocchi`, 1 PV, a mano, carica, bazooka pesante); galleria W7–W9
  (strada, vista al buio), ponte O4, strada sotto U13; mortaio 471–473 (549, 502–504, diagrammi A/B di `MO.dispersione`);
  granate sui mezzi; fine 683/685 con uscita dei mezzi dall’autista (+1 camion, +2 per carico) e +1 per tedesco attivo.
- Regole complete (prima semplificate): sfondamento del blocco col camion (113/351: andando veloce e con i PM per uscire nello
  stesso turno, due controlli d’incidente; se ne fallisce uno resta fuori uso nel blocco e chi è a bordo tira sulla riga del
  fucile semiautomatico; con due camion nel blocco: «Aggancia il cavo» e «Traina» dall’esagono accanto); il 685 legge il 790
  al posto del controllo Evento (`ss.evento_sostitutivo`, anche per il 690 della 21 e il 316 della 23); mortaio sugli edifici
  (791: riga della granata fuori; ucciso = un lato di muro sfondato a caso e chi è dentro tira sulla riga del fucile
  semiautomatico, altrimenti chi è dentro perde un turno). Il «tre uomini» del 47 è solo la rappresentazione della squadra.
- Test `tests/missione20.gd`, `simula.gd -- 4 1 20` (la simulazione guida il convoglio lungo la strada), scatti
  `tests/visivi/missione20_ui.gd`.

## Silver Star — Missione 21 «Sorpresa, sorpresa!» (mappa F con mezza H = «FH», in alto è sud)
- Carte Condizione 1–3 trascritte a vista; i riferimenti neri delle carte 2 e 3 (es. «Q-4/S-3», «Exit») vanno in
  `cond.neri` e muovono i mezzi americani indipendenti (Sherman US 04, motovedetta US 05: `partita.movimento_veicolo`).
- Dati: `tools/costruisci_ss.py` (TEDESCHI_21: 22–25, 31–36, carri 21 Jagdpanther e 30 Panzer; `carri_us` 4 Sherman),
  paragrafi `tools/paragrafi_ss21.py` → `data/paragrafi_ss21.json`.
- Schieramento: regole `sezioni` (A: 4 uomini in E15–I13, B: 4 negli edifici entro 3 da S14) e `max_per_esagono` 2.
  Radio, tedeschi solo per evento casuale (`eventi_continui`), PV di attivazione come nelle regole base.
- Carri SS: `missioni_ss.esegui_carro` interpreta i paragrafi 900–967 di Silver Star (diversi dagli altri libri); i carri
  vanno piano finché non sono bersagliati (`piano_finche_colpito`, `colpito_ss`).
- Motore `scripts/motore/missione21_ss.gd` (p.ss.m21): granatieri sui carri in reazione T (seguono il carro con
  `dopo_sposta`, 425/426/584/585), tedeschi nascosti in reazione H (583/586, senza autoconservazione), cannone navale
  US 03 con i serventi J e K (474/476/477, carica e spara in turni diversi), Sherman di soccorso (582, −3 PV se fuori
  uso), motovedetta (587, 704/705/337/255: raccoglie chi è accanto, mitragliatrice pesante, esce quando tutti sono a
  bordo; bottone «Sali sulla motovedetta»), scelta 366 (582/587), guado H11, cingolo 697, eventi 212/116/117/221/222.
  Fine: nessun tedesco attivo (feriti gravi in un edificio salvi) o uscita in motovedetta; −2 PV se il cannone resta
  senza serventi.
- Correzioni generali: il vantaggio dei paragrafi SS va in `round.vantaggio_forzato`; la regola della Missione 1 sul
  tedesco 34 (Condizione 4) non vale più nelle altre missioni.
- Regole complete (prima semplificate): settore coperto del cannone navale (253: semipiano D3–E3–E2; con il bersaglio
  fuori settore i due serventi spendono un’azione ciascuno per girarlo, poi tiro rapido se resta un turno; con un solo
  servente non si gira); 250 (il carro fermo bombarda: mezzo, cannone, americano in edificio, poi l’edificio più vicino con +4;
  il primo colpo sfonda un muro, il secondo lo riduce in macerie, −1 PV); motovedetta 3D con scafo, plancia, albero e
  mitragliatrice pesante.
- Test `tests/missione21.gd`, `simula.gd -- 4 1 21`, scatti `tests/visivi/missione21_ui.gd`.

## Silver Star — Missione 22 «Un altro ponte di troppo?» (mappa F con mezza G = «FG», in alto è est)
- Carte Condizione 1–4 trascritte a vista. `tools/paragrafi_ss_testo.py` ora corregge anche i numeri con «1» letto «4» (482 al
  posto di 182, 490–492 al posto di 190–192): il 480 della Missione 19 era sbagliato (è «torrente invalicabile», op
  `ss_torna_indietro`), il vecchio testo era il 180.
- Dati: TEDESCHI_22 (26–29, 38, 40–46, cannone anticarro 371/372, mortaio 471–473 come nella 20, Panzer 67 con primo turno
  415), paragrafi `tools/paragrafi_ss22.py`. Galleria W7–W9 condivisa con la 20 (regola `galleria_ss`).
- Motore `scripts/motore/missione22_ss.gd` (p.ss.m22): semicingolato (MMG, una cassetta) e jeep della squadra; +1 PV per gli
  esagoni O4, W8, V14, K14, J14, I15; grande ponte I15–J14–K14 al 483 (strada; distrutto = macerie); sotto il ponte con le regole
  già esistenti di Purple Heart 17 (`sotto_ponte`: vista, modificatori, movimento) e i bottoni «Scendi sotto il ponte»,
  «Risali sul ponte», «Disinnesca l’esplosivo» (2 azioni, +1 PV, 210: +2); esplosioni 181 (primo scoppio un tratto, secondo
  crollo → 260, scelta 330/994), 182/191/194/204/225; genieri tedeschi col semicingolato (216/217/218, reazioni T, E 261,
  G 158/481, H 153: l’autista porta i genieri sul ponte e ne lascia uno per esagono senza esplosivo); cecchino 26 col
  detonatore di V14 (599/219/598); panzerfaust (208/209); cannone anticarro (265–268, settore di tiro); fine 269/330/994.
- Regole complete (prima semplificate): tre livelli del grande ponte (sopra, fra i sostegni, a terra sotto il ponte: chi entra
  da un esagono che non è la strada resta a terra e paga il terreno di sotto; vista fra i livelli; granate e cariche solo sul
  livello di chi lancia); grande ponte disegnato in 3D con piloni e pedine all’altezza giusta; regola 300 dei carri negli
  edifici e nel filo spinato (in `veicoli.gd`, vale per tutte le missioni); semicingolato tedesco con i riferimenti 151–157
  (lascia sul ponte il geniere di numero più alto con turni, si ferma e spara se non ne ha, reazione H senza esplosivi;
  152/154 e 157 agli estremi); l’ufficiale 40 dà i turni secondo il 158.
- Carta Condizione 4, X15: il rimando rosso 411 è stampato davvero così sulla carta originale (verificato sulla scansione), ma il
  411 è un paragrafo della 23 (Panzer nascosto in S13, che sulla mappa FG è torrente): nella 22 è un errore di stampa e non ha
  effetto. Le regole del 300 sono provate nella 23.
- Test `tests/missione22.gd`, `simula.gd -- 4 1 22`, scatti `tests/visivi/missione22_ui.gd`.

## Silver Star — Missione 23 «Sconosciuti nella notte» (mappa F, in alto è sud)
- Carte Condizione 1–3 trascritte a vista (la 3 ha i riferimenti neri per lo Sherman US 07). Tabelle perse dall’OCR (316, 318,
  381, 385, 387, 389, 441, 512, 516, 610, 611, 615, 194, 208, 209, 218) rilette dalle pagine del libretto. Le carte delle pattuglie
  55–58 e 62–65, del superstite US 06 e dello Sherman US 07 lette dalle scansioni (foglio s17, carte ruotate).
- Correzione: nella Missione 21 i PV dei tedeschi sono per chi viene ucciso o ferito gravemente (+1) e per i carri fuori uso (+3),
  non all’attivazione (`pv_eliminato`).
- Motore `scripts/motore/missione23_ss.gd` (p.ss.m23): nebbia (vista 3 → 5 al 387 → 10 al 318, op base `vista`); +1 PV per W8,
  O14, Q16, S13, V14; segnalini delle pattuglie NN (5 PM) e MM (4 PM) che avanzano verso l’americano più vicino (nelle
  Operazioni un esagono per ogni esagono percorso dalla squadra, nei Round all’inizio di ogni Round), 620/492 quando si vedono,
  380/383 per schierarle intorno al segnalino (+4/+5 PV), azioni 730/735/739/762; razzi illuminanti e fili d’inciampo (esagono e
  sei intorno illuminati fino a fine Round, tiro del tedesco nascosto 625/629); filo spinato (+1 PM nei Round, a terra entrando,
  0 uscendo = ferita); edifici fortificati con le mitragliatrici 59/66 (−2 a chi spara da fuori); Panzer 67 nascosto (415) e 68
  in arrivo (consapevolezza per il rumore); superstite US 06 nella squadra; scelta 442 (Sherman US 07 con 17 PV, o da soli con
  14); fine nella Condizione 3 dopo s7 e s8 senza tedeschi attivi (feriti gravi salvi in un edificio o nella galleria).
- Azioni base 760 e 761 ora gestite per tutte le missioni Silver Star.
- Regole complete (prima semplificate): edificio fortificato 517 (finestre su tutti i lati, porta murata che si sfonda, tiro
  al muro +4 con la tabella dei colpi dell’appendice B, distrutto = macerie e +2 PV; bottone «Spara all’edificio fortificato»);
  regola 300 per il Panzer in casa; 388 (chi ha fallito il 492 spara un tiro rapido al superstite: morto −4 PV, vivo si rifà
  il 492 con l’attivazione a −1); 499 (chi fallisce il controllo è inconsapevole per il primo Round: niente turni).
- Ancora approssimati: le posizioni A–D dei diagrammi di schieramento 1–4 delle pattuglie (il dado 0–1: 1, 2–3: 2, 4–5: 3,
  6–7: 4, 8–9 si ritira è quello del libretto). I diagrammi non sono nel libretto, nelle carte, nelle mappe né nelle immagini
  del mod TTS: servono una foto o una scansione.
- Test `tests/missione23.gd`, `simula.gd -- 4 1 23`, scatti `tests/visivi/missione23_ui.gd`.

## Silver Star — Missione 24 «Il blues del mulattiere» (mezze mappe G e H, in alto è ovest; poi mappa F)
- Carte Condizione 1–3 trascritte a vista (la 1 vale per le mappe G/H, la 2 e la 3 per la mappa F); carte 72–77 e pattuglia 78–81.
- Motore `scripts/motore/missione24_ss.gd` (p.ss.m24): schieramento a sezioni (un comandante in D9, il resto in I9/J9); telefono
  (320); scarico di 6 muli dalla chiatta in K8 (179: 9 il mulo scivola, −1 PV per mulo perso); muli come segnalini (`s.ss.m24.muli`)
  guidati da un soldato (uno o due, bottoni «Prendi i muli» / «Lascia i muli»), che seguono chi li guida, non entrano nei dirupi,
  al massimo 4 per esagono; chi guida spara solo di rapido e niente bazooka/BAR/mitragliatrici; danni ai muli (527, carico che
  esplode), mulo imbizzarrito (529), calpestati (500), furto dei muli (747: il tedesco li porta verso U19/Y17 ed esce: −1 PV,
  −2 per mulo); reazione speciale M (prima i muli); uscita a nord Y10–Y14 dopo il 175 e passaggio alla mappa F (631,
  `cambia_mappa`), rientro fra A19 e C19; Condizione 3 (637): uscita dall’angolo nord-est W1–Y3, +1 per americano, +2 per mulo,
  +1 per tedesco attivo rimasto, −2 per mulo rimasto, 21 PV. Pattuglia 78–81 con i segnalini della 23 (525/741/633/745).
  Mortaio 77 con il codice del mortaio della 20 (501 → 549, 502–504).
- Azioni base aggiunte per Silver Star: 635, 848, 849, 883, 884, 846, 847, 740, 749, 520, 322.
- Regole complete (prima semplificate): coordinate del cecchino 76 al mortaio (520/524, segnalino nell’esagono più vicino a
  Y1 fuori dalla gittata minima, poi diagramma B); rientro sulla mappa F a piedi da A19–C19 con i normali controlli di
  paragrafo, muli al seguito; muli feriti a 2 PM; al massimo 4 muli in K8 durante lo scarico (bottone «Scarica i muli»);
  748 come il 499, con i muli.
- Ancora approssimati: i diagrammi di schieramento della pattuglia (vedi la 23).
- Test `tests/missione24.gd`, `simula.gd -- 2 1 24`, scatti `tests/visivi/missione24_ui.gd`.

## Effetti 3D (`scripts/ui/effetti3d.gd`)
- Notte (missioni 4, 6, 9, 12, 13, 16, 19, 23): luna fredda e debole; una maschera per esagono (`luce_mask`, r = in vista,
  g = bengala) tiene chiari gli esagoni che la squadra vede e scurisce il resto; i bengala scendono piano con una luce calda
  che tremola e scaldano gli esagoni illuminati.
- Nebbia procedurale (missioni 3 e 23): quattro strati di rumore frattale che scorrono (`nebbia3d.gdshader`) più chiazze
  sul terreno; si apre dove la squadra vede e vicino alla camera; densità dal limite di visibilità.
- Acqua (`acqua3d.gdshader`): increspature a più ottave che scorrono, normali dal rumore, colore dal bordo torbido al centro
  profondo, riflesso del cielo con Fresnel, schiuma lungo le sponde.
- Colpi: vampata alla bocca, traccianti (raffica per le armi automatiche), sbuffo all’arrivo; esplosioni con lampo, fiamma,
  detriti e fumo; incendi persistenti con fiamme, fumo e luce tremolante; relitti che fumano. Particelle CPU (vanno con GL
  Compatibility), glow leggero, niente bianchi bruciati.
- Scatti: `tests/visivi/effetti3d.gd`.

## Mappe realistiche di Silver Star
- `tools/costruisci_mappe_ss.py --realistiche <FH> <FG>`: i ridisegni moderni di F+H e F+G (`tools/mappe_ss/realistiche/`,
  stessa inquadratura delle scansioni TTS) portati nel reticolo del gioco; F e G+H si compongono come le mappe originali.
  Ora tutte le mappe del gioco (A, B, C, A+D, B+E, F, F+H, F+G, G+H) hanno la versione realistica (menu «Grafica»).
- Scatti: `tests/visivi/realistiche.gd`.


## Carte dei tedeschi
- `tools/costruisci_carte_tedesche.py <Mods TTS> <Cards_ready_to_print_v1.5.pdf>`:
  - `assets/carte/base/` = carte base con la nuova grafica (67 dal mod TTS, 9 dal PDF);
  - `assets/carte/orig/{mo,ph,ss}/` = carte originali stampate dei moduli;
  - `assets/carte/nuove/m<N>/` = 192 carte ridisegnate (foto di una carta base della stessa categoria, testi in italiano,
    tabella Condizione/Speciale della missione).
  - Le foto che non sono soldati (`FOTO_ESCLUSE`: razzi V1, fucili isolati, civili) non si riusano.
- Ogni carta tedesca di ogni missione ha un’immagine (`_percorso_carta` in `principale.gd`). Il menu «Grafica → Carte»
  sceglie fra originali e ridisegnate (dalla missione 9; per le missioni 1–8 esiste solo la nuova grafica).
- Scatti: `tests/visivi/carte_volti.gd`.

## Volti della squadra
- `assets/volti/us_<id>.jpg` (136×136, ritratti generati per A Alex … K Kenny), nella scheda della squadra sopra la pedina,
  con la cornice grigia se il soldato è morto e rosata se è ferito.

## Verso delle miniature 3D
- I modelli in piedi e accovacciati hanno l’arma verso +Z; quelli distesi (prono, morto, ferito) la testa verso −Z.
  `_verso_modello` aggiunge mezzo giro solo a questi ultimi. Il verso segue l’ultimo movimento, tiro o lancio
  (`mappa.direzioni`), altrimenti il nemico più vicino, e si ricalcola a ogni fotogramma.

## Armi senza gittata
- `T.base_per_distanza` e `T.nome_gittata` danno «fuori gittata» per carica da demolizione e tanica (prima la simulazione
  poteva fermarsi con un errore se una routine di tiro le considerava).

## Nuovi modelli 3D (cartella 3D dell’utente)
- `tools/leggi_3mf.py`: legge i 3MF, anche quelli di Bambu Studio con gli oggetti in file separati.
- `tools/montaggi3d.py`: monta i kit di stampa (pezzi stesi sul piatto) posizionando ogni pezzo:
  sidecar Ural M72 (`moto`), aliante da modellismo e la sua versione schiantata (`aliante_relitto`).
- `tools/costruisci_mezzi3d.py` accetta `file.3mf#oggetto` (`#*` tutti, `#max` il più grande) e `@montaggio`;
  per i pezzi sottili forza la riduzione con pymeshlab (serve `libopengl0`).
- Modelli nuovi in `assets/mezzi3d/`: `opel_blitz` (camion: grigio se tedesco, verde oliva se americano),
  `sdkfz251` (semicingolato), `pak40` (cannone anticarro), `mortaio`, `cane`, `faro`, `locomotiva`, `vagone`,
  `moto`, `aliante_relitto`. Tutti con il davanti verso +Z.
- Costruiti nel codice (`mappa3d.gd`): scafi di chiatta e scialuppa (`_scafo`), rampa a traliccio della Missione 5
  (`_traliccio`), stazione radar, antenna, razzo V-2, mine anticarro, filo spinato; l’auto comando è la Kübelwagen
  allungata col tettuccio.
- Dove compaiono: mortaio tedesco di Silver Star 20/22/24 (`ss.mortaio`), cani da guardia (`cane` o carta «Cane…»),
  treno della Missione 17, faro di Purple Heart, installazioni della Missione 5, Typhoon in R15 e relitto in K10
  (Silver Star 20), relitti di semicingolato e camion, `mine_at`, `filo`.
- Scatti: `tests/visivi/mezzi_nuovi.gd`, `tests/visivi/treno_faro.gd`.

## Volti di riserva per la campagna
- `assets/volti/rimpiazzi/r01…r48.jpg`: 48 ritratti nello stesso stile (generati a gruppi di quattro).
  Un soldato americano senza `us_<id>.jpg` riceve sempre lo stesso volto di riserva (hash dell’id).

## Pagina delle missioni a schede
- `_scegli_missione`: le 24 missioni in un’unica schermata, senza elenco da scorrere: griglia 6×4 sugli schermi larghi,
  4×6 in verticale. Ogni scheda: illustrazione a tutta scheda, fascia colorata del modulo con il numero, cartiglio con
  nome e data (o «partita salvata»), cornice d’ottone sull’ultima missione.
- Tocco su una scheda → `_mostra_missione_scelta(n)`: ordine di missione in una finestra con i pulsanti per partire,
  riprendere o ricominciare.

## Animazioni delle miniature (stile da tavolo, senza scheletro)
- In `_aggiorna_pedine` (mappa3d.gd), tutto a tempo su `mappa._t`:
  - verso morbido (`lerp_angle` verso il bersaglio o la direzione, meta `yaw`);
  - passo: mentre scorre fra due esagoni (`mappa.mobili`) la figura saltella e ondeggia, tre passi per esagono;
  - rinculo: `mappa.spari[id]` (istante del tiro o del lancio) → arretra e si inclina per 0,4 s;
  - cambio di posa: la posa vecchia sfuma in 0,3 s (`_fantasma_posa`) mentre compare la nuova;
  - caduta: chi muore cade all’indietro in 0,5 s con l’ultima posa da vivo (meta `posa_viva`), poi resta il
    modello a terra; chi è già morto all’apertura della partita non cade.
- Test: `tests/visivi/animazioni3d.gd` (verifica rinculo, dissolvenza e caduta, salva i fotogrammi).

## Meteo nella vista 3D (solo effetto)
- Neve nelle missioni invernali 3, 11 e 18 (`Effetti3D.NEVE`): fiocchi lenti che ondeggiano, un filo di foschia in più.
- Pioggia: nelle altre missioni piove nel 35% delle partite (`PROBABILITA_PIOGGIA`). La scelta viene dal seme della partita, quindi una partita salvata ritrova lo stesso tempo. La pioggia va e viene, a rovesci e pause, e scurisce un poco la luce.
- Le regole non cambiano. Il giocatore può spegnere tutto in Grafica, voce «METEO» (preferenza `meteo`).
- Le particelle seguono l'inquadratura e il riquadro da cui cadono si allarga con la distanza della camera. In CPUParticles3D non c'è `amount_ratio`, quindi l'intensità passa per la trasparenza delle gocce.
- Test visivo: `tests/visivi/meteo3d.gd`.

## Editor delle mappe (rifatto il 28/11)
- Tre strati in `scripts/ui/editor_mappe.gd`: mappa stampata (`tela`), dati del motore (`strato_dati`), strumenti
  (`strato_attrezzi`); due cursori in basso («MAPPA STAMPATA», «DATI DEL MOTORE») per l'opacità di ciascuno.
- Terreno e Quote: strumenti Seleziona (tocco o trascinamento), Riquadro e Pennello; Nuova/Aggiungi/Togli (col mouse anche
  Maiuscole e Ctrl); Tutti, Nessuno, Inverti, Uguali. Toccando un tipo o un livello lo si dà a tutta la selezione (un solo
  passo di Annulla); «Alza/Abbassa di 1». Le quote sono solo il numero sull'esagono.
- Muri curvi (`ter.curve`: {tipo, punti, lati}): Bézier a più tratti (ancora, controllo, controllo, ancora…); Disegna,
  Modifica, Prolunga, Raddrizza, Elimina. I lati degli esagoni attraversati (`lati_attraversati`) vanno in `lati` con il tipo
  del muro (muro, muretto di pietra, cresta, massicciata); spostando o eliminando il muro si tolgono quelli vecchi.
  In 3D muro e muretto seguono la curva (`mappa3d._muri_curvi`).
- Edifici: oltre a Sposta e pareti, Angolo +/−, Esagoni (mette o toglie un esagono dall'edificio del motore), Allinea esagoni
  (la stanza e il terreno tornano d'accordo, anche dopo uno spostamento), Edificio dagli esagoni selezionati.
- Piani e gallerie: campo `piani` dell'esagono (2 = piano superiore; il vecchio `campanile` della mappa B è convertito,
  `Terreno.torri` lo legge). Gallerie nei dati della mappa (`gallerie`: nome, esagoni in ordine, ingressi, missioni):
  mappa A (Missione 12, G13–R7) e mappe F/FG (W7–W9, Missioni 20, 22, 23). `missioni_mo.esagoni_galleria` e
  `missione20_ss.galleria` leggono i dati e ripiegano sui valori di prima se mancano.
- Filtri per classe (29/11): due file di interruttori sotto i modi. **Terreno**: sei famiglie (`FAMIGLIE`: aperto, strade,
  vegetazione, acqua, edifici, altro) con «Tutti»/«Nessuno»; una famiglia spenta vela i suoi esagoni, li toglie dalla
  selezione e li rende intoccabili (pennello, quota, ponti, lati, edifici, piani, «Tutti», «Uguali»); `esagono_attivo(h)`.
  **Strati** (`STRATI`: colori, quote, lati, muri curvi, ponti, alberi, stanze 3D, piani, gallerie): ognuno si accende da
  solo. Con «Segui la modalità» (acceso) cambiando modo si mostrano solo gli strati di quel modo (`STRATI_DEL_MODO`); lo
  strato del modo è sempre acceso e, se lo si spegne, il modo non modifica nulla. Dipingere un tipo di una famiglia spenta
  la riaccende (`scegli_tipo`). Il bordo giallo «cambiato» vale solo per gli strati accesi.
- Test: `tests/editor_mappe.gd` (`_prove_filtri`); scatti `tests/visivi/editor_mappe.gd` (11–14: solo edifici, edifici con
  quote, senza verde, solo lati).

## Interfaccia delle azioni (rifatta il 29/11)
- Pannello basso di `principale.gd` (altezza adattiva, `CARTA_W` 206): **tedeschi** (`_costruisci_scheda`) in tre box con
  titolo evidenziato. CHI AGISCE: la faccia della carta originale (`_faccia_carta`, ritaglio della parte alta dell'immagine
  fino alla tabella nera) con sotto la tabella ridisegnata nello stile della carta (`tabella_carta.gd`: riga, colonna e
  cella decisiva evidenziate) e il badge «PARAGRAFO n». PERCHÉ (stretto): numero d'azione evidenziato, motivo, chi vede,
  sequenza e descrizione dei paragrafi; niente tabella. COSA SUCCEDE (largo, peso 1,6): solo ciò che accade; la riga
  «Numero d'azione tedesco» non si ripete (`_scheda_riga`). **Americani** (`box_comandi`): due box, CHI AGISCE (carta
  americana `_carta_americana`: barra col nome, ritratto sopra, striscia IN/PC/WS/PM, armi e stati sotto) e AZIONI
  (titolo, aiuto, comandi a gruppi). Senza soldato scelto, a fine missione e nello schieramento resta solo AZIONI.
- Scatti: `tests/visivi/scheda_azioni.gd` (turno tedesco, turno americano, mira, consapevolezza, iniziativa).

## Pannello azioni: barre colorate e altezza adattiva (29/11)
- `_box_titolato`: ogni box ha una barra colorata col titolo (CHI AGISCE ottone, PERCHÉ azzurro, COSA SUCCEDE rosso, AZIONI verde); il badge del paragrafo sta nella barra di CHI AGISCE.
- Altezza: il pannello resta ancorato in basso e prende l'altezza del contenuto più alto, con massimo il 30% dell'altezza (170–300); oltre, il testo scorre dentro il box (`_adatta_pannello`). Durante la riproduzione non si restringe nello stesso passo (`_alt_passo`), per non far ballare la mappa.
- Testo più piccolo (PERCHÉ 12, COSA SUCCEDE 13). Ritratti `assets/volti` raddoppiati (272 e 192 px, Lanczos + nitidezza): i dettagli veri sono quelli dell'originale 136/96.
- La mappa si centra sul tedesco che agisce (`_riproduci`) e sul soldato americano a inizio turno (`_centra_agente`, una volta per turno).
- Revisione (29/11, 14:40): i box sono riquadri separati che galleggiano sopra la mappa, ancorati in basso (`barra_azioni` dentro `sovra`, `mouse_filter` IGNORE negli spazi vuoti); la mappa occupa tutta l'altezza e `mappa.margine_basso` fa centrare gli agenti nella parte visibile. CHI AGISCE ha altezza fissa (`CHI_ALT` 290, carta tedesca e americana uguali); PERCHÉ, COSA SUCCEDE e AZIONI hanno ognuno la propria altezza (massimo 30%, poi scorrono).

## Correzioni mappe A e B, allineamento B, piano superiore (29/11 sera)
- Correzioni dal pacchetto esportato dall'editor (`ambush_mappe_corrette-2.json`) applicate a `data/mappa_a(_3d).json` e `data/mappa_b(_3d).json` (la chiave `gallerie` della A è rimasta). Nel pacchetto ci sono anche BE, FH, GH con modifiche: non applicate (non richieste).
- Mappa B: i puntini al centro degli esagoni derivavano di circa 35 px da sinistra a destra (passo di colonna +0,9%). `tools/riallinea_mappa_b.py` misura i puntini di A e B, adatta una trasformazione affine e porta la B nel reticolo della A (immagine, maschere 3D e coordinate 3D). La `mappa_b_realistica.jpg` era già allineata e non è stata toccata. Nota: la BE ha una deriva simile ma minore (circa 20 px), non corretta.
- Primo piano: ogni stanza può avere `lati2` (pareti del piano di sopra); l'editor ha «Piano delle pareti: Terra / Primo piano» (`piano_ed`, `_lista_lati`), angoli aggiunti o tolti dividono entrambi i piani; la vista 3D (`_stanza`) costruisce piano terra e primo piano con le rispettive pareti e una cornice in mezzo. Il campanile di S13 ha finestre su tutti e quattro i lati al primo piano.
- Le modifiche salvate sul dispositivo (user://mappe) hanno la precedenza sui dati del gioco: dopo la pubblicazione, nell'editor serve «Originale» per A e B.

## Tutorial (missione 1) e manuale completo
- Avvio: nella pagina delle missioni, missione 1, bottone «Tutorial». Comincia una partita nuova della missione 1 in modo passo passo; nello stato della partita c'è `s.tutorial = {"viste": [...], "auto": bool}`.
- Testi: `scripts/ui/tutorial_testi.gd`, 34 capitoli in 6 parti. I 26 capitoli con `auto` si aprono da soli la prima volta che succede la cosa di cui parlano; gli altri (mitragliatrici, edifici e piani, mine, armi catturate, veicoli, notte e acqua, campagna, comandi) si leggono dall'indice. Ogni pagina spiega cosa succede, come lo decide il gioco e perché, con consigli; i numeri vengono dalle tabelle del motore (pista, modificatori, gittate, danni, disinceppamento). Fonte delle regole: RESTAURO N.009 v2.0 (cartella «Materiale originale»).
- Riquadro: `scripts/ui/tutorial.gd`. Carta sopra la mappa, trascinabile dalla testata, «Riduci» lo trasforma nella linguetta TUTORIAL. Le pagine non scorrono: se una non sta nell'area della mappa il carattere scende fino a 12. Una cornice dorata pulsa attorno alla zona di cui parla la pagina (`ev`: barra, squadra, mappa, pista, obiettivi, rapporto, azioni, scheda). Spazio e Invio vanno avanti, Esc riduce.
- Inneschi in `principale.gd`: `_tut_passo` (fasi della riproduzione), `_tut_voce` (righe del rapporto: dadi, paragrafi, danni, Round), `_tut_fase` (schieramento, Operazioni, il tuo turno con bazooka e cariche, fine missione), `_tut_modo` (tiro, granata, carica, trascina). Durante la riproduzione la lezione la ferma finché non la chiudi (`_attendi_lezione` tiene vivo il controllo anti-blocco). Catene: benvenuto e Operazioni, attivazione e Round, consapevolezza e linea di vista, fine scontro e PV.
- Manuale: «Regole in breve» ha il bottone «Manuale completo», disponibile in ogni missione; l'indice permette anche di spegnere le lezioni automatiche.
- Test: `tests/visivi/tutorial_m1.gd` gioca la missione 1 dall'interfaccia, fotografa ogni lezione e controlla che ogni pagina di ogni capitolo stia nello schermo (verificato a 1024×768, 1366×900, 2048×1536).

## Soldati animati nella vista 3D (Mixamo)
- Personaggi: `assets/soldati_animati/fante_americano.fbx` e `fante_tedesco.fbx`. Sono i soldati Meshy ridotti a 12 mila triangoli con `tools/riduci_soldato.py`, riggati da Stefano su Mixamo (scheletro standard, 41 ossa).
- Animazioni: `assets/soldati_animati/animazioni.res`, una AnimationLibrary di 25 animazioni compresse (237 KB). La costruisce `tools/costruisci_animazioni_soldati.gd` dentro un progetto di appoggio con gli FBX in `a/`; così gli FBX delle animazioni, che si portano dietro la mesh, non entrano nel gioco. Fonti: Pro Rifle Pack / Rifle 8-Way Locomotion, Basic Shooter Pack, Prone Idle/Firing/Reloading, Stand/Crouch/Prone transitions, Death, Dying, Sitting Idle. Lo spostamento orizzontale delle anche è azzerato: la figura la muove il gioco.
- Armi: `assets/soldati_animati/armi/` (Garand, anche per la carabina, BAR, Kar98k, MP40, bazooka, MG), ridotte a 2500–3000 triangoli. Sono salvate col calcio verso +X; la mano destra sta sull'impugnatura e la canna punta verso la mano sinistra. Quando le mani si separano (lancio, caduta) l'arma resta attaccata a una mano con l'ultima posizione.
- `scripts/ui/soldato3d.gd`: sceglie l'animazione dallo stato. Ci sono tre posture con i passaggi (in piedi, accovacciato, prono, anche concatenati), corsa e camminata accovacciata quando la figura si muove, tiro in piedi e da prono (da accovacciato un rinculo della figura), granata, colpito, morti diverse (accovacciato, prono, alle spalle, di fronte), agonia per gli incapacitati, seduto sui mezzi, arma abbassata per i prigionieri. La velocità segue quella della riproduzione.
- `mappa.gd` registra anche `lanci` e `colpi` (con l'esagono del tiratore, per la morte alle spalle).
- `mappa3d.gd`: niente basetta; un anello a terra solo per chi è selezionato o di turno. Il cane resta la vecchia miniatura. Le miniature in `assets/soldati3d/` non si caricano più.
- Test: `tests/visivi/animazioni3d.gd` (sequenza delle animazioni e arma in mano), `tests/visivi/soldati3d_scena.gd` (scena con più soldati).
