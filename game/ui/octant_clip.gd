extends RefCounted
## Presentation-only eight-orientation atlas contract. Does not choose targets,
## change positions, trigger damage, or read/write save state.
const ROWS := ["up", "up_right", "right", "down_right", "down", "down_left", "left", "up_left"]
const ANGLES := ["right", "down_right", "down", "down_left", "left", "up_left", "up", "up_right"]
const CARDINAL := ["down", "left", "right", "up"]
const REQUIRED := ["idle", "walk", "run", "bite", "mark"]
const ACTIONS := ["idle", "walk", "run", "bite", "mark", "sit", "sleep"]
const LOOPED := ["idle", "walk", "run"]
const MARGIN_DEG := 6.0
const CARDINAL_FROM_DIAGONAL := {
	"up_right": "right", "down_right": "right", "down_left": "left", "up_left": "left",
}


static func choose(way: Vector2, previous: String) -> String:
	if way.length_squared() < 0.000001:
		return previous if previous in ANGLES else "down"
	var angle := rad_to_deg(way.angle())
	var ix := posmod(int(floor((angle + 22.5 + 0.00001) / 45.0)), 8)
	var chosen: String = ANGLES[ix]
	var old := ANGLES.find(previous)
	if old >= 0:
		var from_center := absf(wrapf(angle - old * 45.0, -180.0, 180.0))
		if from_center <= 22.5 + MARGIN_DEG:
			return previous
	return chosen


## Known octant headings on a legacy action resolve to a real cardinal row;
## other unknown strings retain legacy first-row draw behaviour.
static func heading(clip: Dictionary, wanted: String) -> String:
	var rows: Array = clip.rows
	if wanted in rows:
		return wanted
	var fallback: String = CARDINAL_FROM_DIAGONAL.get(wanted, "")
	return fallback if fallback in rows else String(rows[0])


static func enabled(clip: Dictionary) -> bool:
	return bool(clip.get("octant", false))


static func scale_for(clip: Dictionary, face: String, legacy_down_scale: float) -> float:
	return float(clip.direction_scale[face]) if enabled(clip) else (legacy_down_scale if face == "down" else 1.0)


static func _number(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v))


static func _integer(v: Variant) -> bool:
	return _number(v) and float(v) == floorf(float(v))


## Shape-only contract: offline review checks each unique authored pose and
## asset/identity/rights digests. Runtime must NEVER infer approval from shape.
static func validate_clip(action: String, spec: Dictionary, texture: Texture2D) -> Dictionary:
	if not action in ACTIONS or texture == null or spec.get("rows") != ROWS:
		return {}
	var cell: Variant = spec.get("cell_px")
	var pivot: Variant = spec.get("pivot")
	var times: Variant = spec.get("frame_ms")
	var scales: Variant = spec.get("direction_scale")
	var loop: Variant = spec.get("loop")
	if not _integer(cell) or int(cell) < 64 or int(cell) > 512:
		return {}
	if not pivot is Array or pivot.size() != 2 or not _integer(pivot[0]) or not _integer(pivot[1]):
		return {}
	if pivot[0] < 0 or pivot[0] >= cell or pivot[1] < 0 or pivot[1] >= cell:
		return {}
	if not times is Array or not scales is Dictionary or scales.size() != 8 or not loop is bool or loop != (action in LOOPED):
		return {}
	var minimum := 2 if action in ["idle", "sit", "sleep"] else 4
	if times.size() < minimum or times.size() > 24 or (action == "run" and times.size() != 12):
		return {}
	for ms: Variant in times:
		if not _number(ms) or ms < 16 or ms > 3000:
			return {}
	for dir: String in ROWS:
		var scale: Variant = scales.get(dir)
		if not _number(scale) or scale < 0.5 or scale > 1.5:
			return {}
	if texture.get_size() != Vector2(int(cell) * times.size(), int(cell) * 8):
		return {}
	# Contact is strictly a visual frame boundary, never a combat event.
	var contact: Variant = spec.get("contact_frame", -1)
	if not _integer(contact):
		return {}
	if action in ["bite", "mark"]:
		if contact <= 0 or contact >= times.size() - 1:
			return {}
	elif contact != -1:
		return {}
	var durations: Array = times.map(func(v: Variant) -> float: return float(v))
	return {
		"texture": texture, "cell": int(cell), "pivot": Vector2(pivot[0], pivot[1]),
		"rows": ROWS.duplicate(), "ms": durations, "facing_ms": {},
		"octant": true, "loop": loop, "action": action,
		"direction_scale": scales.duplicate(), "contact_frame": int(contact),
	}


## Only accept a complete reviewed action family. Any malformed member rejects
## the entire pack; no partial replacement in normal play.
static func validate_pack(art_id: String, manifest: Dictionary, textures: Dictionary) -> Dictionary:
	if manifest.get("schema") != 1 or manifest.get("art") != art_id or manifest.get("gear_policy") != "legacy_when_worn":
		return {}
	var specs: Variant = manifest.get("clips")
	if not specs is Dictionary or specs.size() < REQUIRED.size() or specs.size() > ACTIONS.size() or textures.size() != specs.size():
		return {}
	for action: String in REQUIRED:
		if not specs.has(action):
			return {}
	var out := {}
	for action: Variant in specs:
		if not action is String or not specs[action] is Dictionary or not textures.get(action) is Texture2D:
			return {}
		var clip := validate_clip(action, specs[action], textures[action])
		if clip.is_empty():
			return {}
		out[action] = clip
	return out


static func phase_frame(clip: Dictionary, phase: float, contact_phase: float = -1.0) -> int:
	# Non-looping pose tracks occupy the already-authored event window. Align the
	# source contact pose onset with existing presentation beat, without emitting a hit.
	var times: Array = clip.ms
	var total := 0.0
	for ms: Variant in times:
		total += float(ms)
	var at := clampf(phase, 0.0, 1.0) * total
	var contact: int = int(clip.get("contact_frame", -1))
	if contact > 0 and contact_phase > 0.0 and contact_phase < 1.0:
		var contact_at := 0.0
		for i: int in contact:
			contact_at += float(times[i])
		at = at / total / contact_phase * contact_at if phase < contact_phase else lerpf(contact_at, total, clampf((phase - contact_phase) / (1.0 - contact_phase), 0.0, 1.0))
	at = minf(at, total - 0.0001)
	for i: int in times.size():
		if at < float(times[i]):
			return i
		at -= float(times[i])
	return times.size() - 1
