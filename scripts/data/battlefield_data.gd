class_name BattlefieldData
extends RefCounted
## Chọn phông nền trận đấu theo chế độ và chương Hải Trình.
## Thiếu file sẽ tự quay về res://background.jpg (Marineford), không báo lỗi.

const DEFAULT_PATH := "res://background.jpg"
const DIR := "res://assets/backgrounds/battle/"

const CHAPTER_BACKGROUNDS := {
	0: DIR + "east_blue.jpg",
	1: DIR + "alabasta.jpg",
	2: DIR + "skypiea.jpg",
	3: DIR + "impel_down.jpg",
	5: DIR + "wano.jpg",
}

const MODE_BACKGROUNDS := {
	"tower": DIR + "impel_down.jpg",
	"arena": DIR + "arena.jpg",
	"logpose": DIR + "open_sea.jpg",
	"event_boss": DIR + "open_sea.jpg",
	"training": DIR + "dojo.jpg",
	"exam": DIR + "dojo.jpg",
}


static func candidate_for(context: Dictionary) -> String:
	if bool(context.get("training", false)):
		return String(MODE_BACKGROUNDS["training"])
	var mode := String(context.get("mode", ""))
	if MODE_BACKGROUNDS.has(mode):
		return String(MODE_BACKGROUNDS[mode])
	if mode == "campaign":
		var stage_num := int(context.get("stage", 0))
		var info := VoyageData.stage(stage_num)
		if not info.is_empty():
			var chapter := int(info.get("chapter", -1))
			if CHAPTER_BACKGROUNDS.has(chapter):
				return String(CHAPTER_BACKGROUNDS[chapter])
	return DEFAULT_PATH


static func path_for(context: Dictionary) -> String:
	var candidate := candidate_for(context)
	if candidate != DEFAULT_PATH and (ResourceLoader.exists(candidate) or FileAccess.file_exists(candidate)):
		return candidate
	return DEFAULT_PATH
