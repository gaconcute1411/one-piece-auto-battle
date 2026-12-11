extends SceneTree

const IMPORT_ROOT := "res://qa_idle_redesign"


func _initialize() -> void:
	var ids: PackedStringArray = DirAccess.get_directories_at(IMPORT_ROOT)
	ids.sort()
	var failures: Array[String] = []
	for character_id in ids:
		var resource_path := "res://animations/%s/spriteframes.tres" % character_id
		var frames: SpriteFrames
		if ResourceLoader.exists(resource_path):
			frames = load(resource_path) as SpriteFrames
		else:
			frames = SpriteFrames.new()
		if frames == null:
			failures.append("Could not load SpriteFrames for %s" % character_id)
			continue
		var frame_paths := PackedStringArray()
		for index in range(1, 9):
			frame_paths.append("res://animations/%s/idle_loop/f%02d.png" % [character_id, index])
		var textures: Array[Texture2D] = []
		var valid := true
		for frame_path in frame_paths:
			var texture := load(frame_path) as Texture2D
			if texture == null:
				failures.append("Could not load %s" % frame_path)
				valid = false
				break
			textures.append(texture)
		if not valid:
			continue
		for clip in ["idle_loop", "battle_loop"]:
			if frames.has_animation(clip):
				frames.remove_animation(clip)
			frames.add_animation(clip)
			frames.set_animation_speed(clip, 6.0)
			frames.set_animation_loop(clip, true)
			for texture in textures:
				frames.add_frame(clip, texture)
		var err := ResourceSaver.save(frames, resource_path)
		if err != OK:
			failures.append("Could not save %s: %s" % [resource_path, error_string(err)])
	if not failures.is_empty():
		for failure in failures:
			push_error(failure)
		quit(1)
		return
	print("Applied 8 idle frames to idle_loop and battle_loop for %d characters." % ids.size())
	quit(0)
