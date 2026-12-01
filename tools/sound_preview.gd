extends SceneTree
## Writes every synthesised placeholder sound to a folder as .wav, to listen to or replace.
## godot --headless --path . -s res://tools/sound_preview.gd -- --out=/abs/dir
const IDS := ["coin", "step", "swing", "hit", "hurt", "mob_die", "alert", "death",
	"quest_done", "quest_failed", "dawn", "ambience_day", "ambience_night", "harbour_bell", "rigging"]


func _process(_d: float) -> bool:
	var out := "user://sound_preview"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var sfx: Node = root.get_node("Sfx")
	for id: String in IDS:
		var w: AudioStreamWAV = sfx.synth(id)
		w.save_to_wav(out.path_join(id + ".wav"))
	print("wrote %d sounds to %s" % [IDS.size(), out])
	quit()
	return true
