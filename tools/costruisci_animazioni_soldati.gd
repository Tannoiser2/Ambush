extends SceneTree
## Costruisce la libreria di animazioni dei soldati 3D (assets/soldati_animati/animazioni.res)
## dagli FBX di Mixamo, senza importare nel progetto del gioco le mesh che ogni FBX si porta dietro.
## Va lanciato dentro un progetto di appoggio che contiene gli FBX nella cartella a/:
##   godot --headless --path /tmp/anim --script <repo>/tools/costruisci_animazioni_soldati.gd -- <repo>/assets/soldati_animati/animazioni.res
## Fonti: Pro Rifle Pack (= Rifle 8-Way Locomotion Pack), Basic Shooter Pack e singole animazioni Mixamo.

## nome nella libreria -> [file in a/, ciclica]
const ELENCO := {
	"fermo": ["sh_rifle_aiming_idle", true],
	"riposo": ["idle", true],
	"cammina": ["walk_forward", true],
	"corre": ["run_forward", true],
	"acc": ["idle_crouching_aiming", true],
	"acc_cammina": ["walk_crouching_forward", true],
	"prono": ["prone_idle", true],
	"spara": ["sh_firing_rifle", false],
	"prono_spara": ["prone_firing_rifle", false],
	"ricarica": ["sh_reloading", false],
	"prono_ricarica": ["prone_reloading", false],
	"granata": ["sh_toss_grenade", false],
	"colpito": ["sh_hit_reaction", false],
	"piedi_acc": ["stand_to_crouch", false],
	"acc_piedi": ["crouch_to_stand", false],
	"acc_prono": ["crouch_to_prone", false],
	"prono_acc": ["prone_to_crouch_transition", false],
	"morte_fronte": ["death_from_the_front", false],
	"morte_schiena": ["death_from_the_back", false],
	"morte_destra": ["death_from_right", false],
	"morte_testa": ["death_from_front_headshot", false],
	"morte_acc": ["death_crouching_headshot_front", false],
	"morte": ["death", false],
	"agonia": ["dying", false],
	"seduto": ["sitting_idle", true],
}

func _init() -> void:
	var uscita: String = OS.get_cmdline_user_args()[0]
	var lib := AnimationLibrary.new()
	for nome in ELENCO:
		var file := "res://a/%s.fbx" % ELENCO[nome][0]
		var sc: Node = (load(file) as PackedScene).instantiate()
		var ap: AnimationPlayer = sc.find_children("*", "AnimationPlayer", true, false)[0]
		var an: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate(true)
		sc.free()
		# niente spostamento orizzontale delle anche: la figura la muove e la gira il gioco
		for t in range(an.get_track_count() - 1, -1, -1):
			var percorso := str(an.track_get_path(t))
			if an.track_get_type(t) == Animation.TYPE_POSITION_3D and not percorso.ends_with("mixamorig_Hips"):
				an.remove_track(t)  # le ossa figlie non traslano: basta la rotazione
				continue
			if an.track_get_type(t) == Animation.TYPE_POSITION_3D:
				for k in an.track_get_key_count(t):
					var v: Vector3 = an.track_get_key_value(t, k)
					an.track_set_key_value(t, k, Vector3(0, v.y, 0))
			if an.track_get_type(t) == Animation.TYPE_SCALE_3D:
				an.remove_track(t)
		an.loop_mode = Animation.LOOP_LINEAR if ELENCO[nome][1] else Animation.LOOP_NONE
		if an.has_method("compress"):
			an.compress()
		lib.add_animation(nome, an)
		print("%-14s %5.2fs  %d tracce" % [nome, an.length, an.get_track_count()])
	var err := ResourceSaver.save(lib, uscita, ResourceSaver.FLAG_COMPRESS)
	print("salvata ", uscita, " errore ", err)
	quit()
