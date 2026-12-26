class_name Frames
extends RefCounted

static func build(texture: Texture2D, cell: Vector2i, animations: Dictionary) -> SpriteFrames:
	var frames := SpriteFrames.new()
	for anim_name in animations:
		var spec: Dictionary = animations[anim_name]
		if not frames.has_animation(anim_name):
			frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, spec.get("fps", 8.0))
		frames.set_animation_loop(anim_name, spec.get("loop", true))
		for col in spec.cols:
			frames.add_frame(anim_name, region(texture, cell, spec.row, col))
	if frames.has_animation("default"):
		frames.remove_animation("default")
	return frames

static func region(texture: Texture2D, cell: Vector2i, row: int, col: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(col * cell.x, row * cell.y, cell.x, cell.y)
	return atlas
