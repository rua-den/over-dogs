extends RefCounted
## Đổi một sự kiện của DogBattle thành cử động và hiệu ứng. Chỉ đọc trận.

const Board := preload("res://ui/board.gd")
const UnitToken := preload("res://ui/unit_token.gd")
const Supply := preload("res://ui/supply_display.gd")
const Gate := preload("res://ui/gate_display.gd")

## Nhịp dừng cho một chiêu ở ×1; ×4 gần như không dừng.
const BEAT_MS := {1: 500.0, 2: 250.0, 4: 40.0}
## Cứu bạn là cảnh chính của game, được dừng lâu hơn.
const RESCUE_BEAT_MS := {1: 900.0, 2: 450.0, 4: 60.0}
## Chiêu có đường đi thì đòn tới nơi ở phần này của thời lượng.
const DOG_STRIKES := {"do": "shove", "can": "bite", "sua": "recoil", "ho": "tap"}
const FOE_STRIKES := {"rat": "scurry", "toad": "toad_hop", "crow": "swoop", "wisp": "flicker", "shell": "slam", "boss": "slam"}
## Khựng một chút khi đòn mạnh chạm, chỉ ở ×1.
const HITSTOP_MS := 70.0
const ARRIVE := {"dig": 0.85, "leap": 0.9, "guard": 0.6, "nip": 0.45, "bark": 0.45, "mark": 0.4}


## Áp sự kiện vào trạng thái hiển thị. Trả {beat: mili giây phải dừng, skill: mã chiêu cần hiện tên, sound}.
static func play(board: Board, event: Dictionary, speed: int) -> Dictionary:
	var actor: UnitToken = board.tokens[int(event.actor)]
	var kind := String(event.kind)
	var skill := String(event.skill)
	var effects: Array = event.effects
	actor.shown_gauge -= 1000
	if actor.shown_mark > 0:
		actor.shown_mark -= 1
	# Che bạn mà không che ai thì chỉ là đòn thường: không hiện tên chiêu.
	if skill == "guard" and not effects.any(func(e: Dictionary) -> bool: return e.kind == "shield"):
		skill = ""
		kind = "attack"

	var length := maxf(240.0, 640.0 / speed)
	var arrive: float = length * ARRIVE.get(skill, 0.0)
	var target: UnitToken = board.tokens[int(event.target)] if int(event.target) >= 0 else null
	var toward := Vector2.ZERO
	if target != null:
		toward = board.cell_vector(target.shown_cell) - board.cell_vector(actor.shown_cell)
	var start := board.centre(actor.shown_cell)
	var hit_at := board.centre(target.shown_cell) if target != null else start
	var moved := false
	var sound := ""
	var rescue := maxf(330.0, 900.0 / speed)
	if skill == "guard":
		_rescue(board, actor, event, rescue)
		arrive = rescue * 0.68

	var strong := false
	var strike := maxf(150.0, 420.0 / speed)
	var sweep := maxf(240.0, 700.0 / speed)
	if kind == "attack" and target != null:
		arrive = strike * UnitToken.CONTACT
		var a := actor.unit
		strong = (a.role == "can" and target.unit.prey_bite) or (a.role == "sua" and target.unit.prey_bark) \
				or (a.is_foe and a.pattern != "boss" and a.acts % 3 == 1)
	elif kind == "sweep":
		# Ô bị quét sáng lên trước, rồi đòn mới chạm.
		arrive = sweep * 0.6
		strong = true
		if target != null:
			board.flash_sweep(target.shown_cell, arrive)

	if kind == "windup":
		actor.shown_windup = true
		board.spawn("warn", start, start, length)
		sound = "windup"
	elif kind == "scare":
		board.spawn("note", start, start, length, 0.0, "Dọa lùi!")
	elif kind == "sweep":
		actor.shown_windup = false
		actor.act("slam", arrive / UnitToken.CONTACT, toward)
		board.spawn("sweep", start, hit_at, sweep - arrive, arrive)

	# Con ra chiêu có chạy thì khiên của nó hiện ở ô đích, lúc đã tới nơi.
	var home := actor.shown_cell
	for effect: Dictionary in effects:
		if effect.kind == "move" and int(effect.unit) == int(event.actor):
			home = int(effect.to)
	var runs := home != actor.shown_cell

	if kind == "summon":
		actor.act("hop", length)
		board.spawn("note",start,start,length,0.0,"Gọi đàn!" if effects.any(func(e: Dictionary) -> bool: return e.kind == "spawn") else "Hết chỗ!")
	for effect: Dictionary in effects:
		if String(effect.kind) in Gate.EFFECTS:
			board.apply_gate_effect(effect)
			continue
		if String(effect.kind) in Supply.EFFECTS:
			board.apply_supply_effect(effect)
			continue
		if effect.kind == "spawn":
			board.show_reinforcement(int(effect.unit),int(effect.to),int(effect.amount))
			continue
		var token: UnitToken = board.tokens[int(effect.unit)]
		var at := board.centre(token.shown_cell)
		var amount := int(effect.amount)
		match String(effect.kind):
			"split_phase":
				token.shown_split_phase = int(effect.to)
				board.show_banner(OdLocale.text("Pha 2: Giáp mở"),length)
			"split_armed":
				token.shown_split_armed = int(effect.to)==1
				board.refresh_gust_markers()
				if token.shown_split_armed:
					token.act("hop",length)
					board.spawn("warn",start,start,length)
					sound = "windup"
				else:
					token.shown_split_used=true
					token.act("hop",length)
			"brace":
				board.spawn("paw_anchor",at,at,length)
			"brace_stop":
				board.spawn("paw_anchor",at,at,length,arrive)
			"magnet_armed":
				token.shown_magnet_armed = int(effect.to)==1
				board.refresh_gust_markers()
				if token.shown_magnet_armed:
					token.act("magnet_charge",length)
					board.spawn("warn",start,start,length)
					sound = "windup"
				else:
					var anchor := board.centre(int(board.sim.stage.magnet_anchor))
					board.spawn("magnet_wave",anchor,anchor,sweep)
			"mirror_pending":
				token.shown_mirror_pending = int(effect.to)
				if token.shown_mirror_pending != 0:
					token.act("mirror_fold",length,Vector2(token.shown_mirror_pending,0))
					board.spawn("warn",start,start,length)
					sound = "windup"
			"mirror_side":
				token.shown_mirror_side = int(effect.to)
				token.act("mirror_fold",length,Vector2(token.shown_mirror_side,0))
			"mirror_guarded":
				board.spawn("mirror_flash",at,at,length,arrive)
			"gust_index":
				token.shown_gust_index = int(effect.to)
				board.refresh_gust_markers()
				if token.shown_gust_index >= 0:
					var direction := int(board.sim.stage.gust_pattern[token.shown_gust_index].direction)
					token.act("gust_charge",length,Vector2(direction,0))
					board.spawn("warn",start,start,length)
					sound = "windup"
				else:
					var index := int(effect.from)
					var row_cells := LateTerrain.gust_cells(board.sim.stage,index)
					var dir := int(board.sim.stage.gust_pattern[index].direction)
					arrive = sweep * .45
					strong = true
					board.flash_gust_row(index,arrive)
					board.spawn("gust_wave",board.centre(row_cells.front() if dir > 0 else row_cells.back()),board.centre(row_cells.back() if dir > 0 else row_cells.front()),sweep)
			"cable_armed":
				token.shown_cable_armed = int(effect.to) == 1
				if token.shown_cable_armed:
					board.spawn("warn", start, start, length)
					sound = "windup"
				else:
					arrive = sweep * .45
					strong = true
					board.flash_cable_span(arrive)
					var poles: Array = board.sim.stage.cable_poles
					board.spawn("cable_arc",board.centre(int(poles[0])),board.centre(int(poles[1])),sweep)
			"net_column":
				token.shown_net_column = int(effect.to)
				var column := maxi(int(effect.to), int(effect.from))
				if kind == "net_warn":
					board.spawn("warn", start, start, length)
					sound = "windup"
				else:
					arrive = sweep * .45
					strong = true
					board.flash_net_column(column, arrive)
					board.spawn("net_wake",board.centre(column),board.centre((Board.ROWS - 1) * Board.COLS + column),sweep)
			"move":
				moved = true
				var to := int(effect.to)
				var style: String = {"dig": "burrow", "leap": "arc", "zoom": "zoom"}.get(skill, "walk")
				var goal := board.centre(to)
				token.shown_cell = to
				if effect.get("source", "") == "assist":
					# Keep the strike origin and facing until contact, then run.
					token.move_to(board.cell_position(to), 260.0 / speed, "walk", arrive)
					continue
				if skill == "guard":
					# _rescue đã cho Vàng chạy.
					continue
				token.move_to(board.cell_position(to), length * (1.0 if skill in ["dig", "leap", "zoom"] else 0.6) if skill != "" else 260.0 / speed, style)
				match skill:
					"dig":
						board.spawn("mound", at, goal, length)
					"leap":
						board.spawn("arc", at, goal, length)
					"zoom":
						board.spawn("zoom_trail", at, goal, length)
				start = goal
				if target != null:
					toward = board.cell_vector(target.shown_cell) - board.cell_vector(to)
			"push":
				var to := int(effect.to)
				board.spawn("push_arrow", at, board.centre(to), length)
				token.shown_cell = to
				token.move_to(board.cell_position(to), length * 0.6, "push")
				if effect.get("source") == "magnet":
					token.face(board.cell_vector(to)-board.cell_vector(int(effect.from)))
				elif effect.get("source") == "gust":
					token.direction = "right" if int(effect.to) > int(effect.from) else "left"
				else:
					token.direction = "up" if effect.get("source") == "current" else ("down" if token.unit.is_foe else "up")
			"shell_crack":
				board.spawn("note", at, at, length, arrive, "Vỡ vỏ!" if int(effect.to) == 0 else "Rạn vỏ")
			"damage":
				token.shown_hp = int(effect.to)
				token.delay_bars(arrive)
				var away := board.cell_vector(token.shown_cell) - board.cell_vector(actor.shown_cell)
				token.hurt(arrive, away, float(amount) / token.unit.max_hp * 4.0)
				board.spawn("num_damage", at, board.centre(token.shown_cell), length, arrive, str(amount))
				sound = "hit" if sound == "" else sound
			"heal":
				token.shown_hp = int(effect.to)
				var delay := 0.0
				if skill == "bark":
					# Tha đồ từ chỗ quái gục về cho bạn.
					delay = arrive + length * 0.6
					board.spawn("fetch", hit_at, at, length * 0.8, arrive)
					token.delay_bars(delay)
				board.spawn("heart", at, at, length, delay)
				board.spawn("num_heal", at, at, length, delay, str(amount))
			"shield":
				token.shown_shield = int(effect.to)
				var own := runs and int(effect.unit) == int(event.actor)
				var after := (rescue if skill == "guard" else length) if own else arrive
				var spot := board.centre(home if own else token.shown_cell)
				token.delay_bars(after)
				board.spawn("bubble", spot, spot, length, after)
				board.spawn("num_shield", spot, spot, length, after, str(amount))
			"blocked":
				token.shown_shield = int(effect.to)
				board.spawn("num_blocked", at, at, length, arrive, str(amount))
			"gauge":
				var up := int(effect.to) > int(effect.from)
				token.shown_gauge = int(effect.to)
				token.delay_bars(arrive)
				token.flash_gauge(up)
				board.spawn("gauge_up" if up else "gauge_down", at, at, length, arrive)
				if skill == "howl" and up:
					token.act("howl", length * 0.8, Vector2.ZERO, length * 0.25)
					board.spawn("note", at, at, length, length * 0.25, "Auu!")
			"mark":
				token.shown_mark = int(effect.to)
				board.spawn("paw", at, at, length * 0.7, arrive)
			"focus":
				token.shown_focus = int(effect.to)
				if int(effect.to) >= 0:
					var puller: UnitToken = board.tokens[int(effect.to)]
					var turn := board.cell_vector(puller.shown_cell) - board.cell_vector(token.shown_cell)
					board.spawn("alert", at, board.centre(token.shown_cell), length, arrive)
					if skill == "guard":
						# Giật đầu quay sang Vàng đúng lúc nó sủa.
						token.act("snap", length * 0.35, turn, arrive)
					else:
						token.face(turn)
			"faint":
				token.shown_hp = 0
				token.delay_bars(arrive + 120.0 / speed)

	match skill:
		"":
			if kind == "attack" and target != null:
				var a := actor.unit
				var style: String = FOE_STRIKES.get(a.tag, "lunge") if a.is_foe else DOG_STRIKES.get(a.role, "lunge")
				actor.act(style, strike, toward)
				match style:
					"recoil":
						board.spawn("bark_shot", start, hit_at, arrive * 0.7, arrive * 0.3)
					"bite", "scurry":
						board.spawn("bite", start, hit_at + Vector2(0, board.cell_px * 0.2), strike * 0.45, arrive)
					"slam", "toad_hop", "shove":
						board.spawn("impact", start, hit_at, strike * 0.5, arrive)
					"tap":
						board.spawn("impact", start, hit_at.lerp(start, 0.35), strike * 0.3, arrive)
		"guard":
			pass
		"herd":
			board.spawn("circle", start, hit_at, length)
			actor.act("circle", length * 0.8, toward)
		"aura":
			board.spawn("glow", start, start, length)
			actor.act("hop", length * 0.6)
		"nip":
			actor.act("heel", length, toward)
			board.spawn("bite", start, hit_at + Vector2(0, board.cell_px * 0.2), length * 0.7, arrive)
		"dig":
			# Đứng sẵn cạnh mồi thì vẫn đào tại chỗ.
			if not moved:
				actor.move_to(actor.position, length, "burrow")
				board.spawn("mound", start, start, length)
			board.spawn("impact", start, hit_at, length * 0.4, arrive)
		"leap":
			if not moved:
				actor.act("hop", length, toward)
			board.spawn("impact", start, hit_at, length * 0.5, arrive)
		"bark":
			actor.act("lunge", length * 0.6, toward)
			board.spawn("bark_ring", start, hit_at, length)
		"mark":
			actor.act("lunge", length * 0.5, toward)
			board.spawn("sniff", start, hit_at, length)
		"trick":
			actor.act("spin", length)
			board.spawn("twirl", start, start, length)
			for effect: Dictionary in effects:
				if effect.kind == "gauge":
					var at := board.centre(board.tokens[int(effect.unit)].shown_cell)
					board.spawn("question", at, at, length, length * 0.25)
		"howl":
			actor.act("howl", length)
			board.spawn("howl_ring", start, start, length)
			board.spawn("moon", start, start, length)
		"nap":
			actor.act("sleep", length)
			board.spawn("zzz", start, start, length)
			board.spawn("snore", start, start, length)

	if skill != "":
		sound = "bark" if skill in ["guard", "bark", "herd"] else "skill"
	var beat: float = RESCUE_BEAT_MS[speed] if skill == "guard" else BEAT_MS[speed]
	var basic := kind == "attack" or kind == "sweep"
	return {"beat": beat if skill != "" or kind == "sweep" else 0.0, "skill": skill, "sound": sound,
			"sound_delay": arrive if basic else 0.0, "stop_in": arrive if strong and speed == 1 else -1.0}


## Vàng cứu bạn: bạn run lên, Vàng phóng tới trước mặt bạn (dù ô đích ở đâu), sủa "Gâu!", rồi về ô.
static func _rescue(board: Board, actor: UnitToken, event: Dictionary, total: float) -> void:
	var friend: UnitToken = null
	var goal_cell := actor.shown_cell
	for effect: Dictionary in event.effects:
		if effect.kind == "shield" and int(effect.unit) != int(event.actor):
			friend = board.tokens[int(effect.unit)]
		elif effect.kind == "move" and int(effect.unit) == int(event.actor):
			goal_cell = int(effect.to)
	if friend == null:
		return
	var friend_at := board.centre(friend.shown_cell)
	var start := board.centre(actor.shown_cell)
	# "Trước mặt" là phía quái (phía trên bàn), lệch về bên Vàng xuất phát để khỏi đè con quái đối diện.
	var side := -1.0 if start.x < friend_at.x else 1.0
	var front := friend_at + Vector2(side * 0.5, -0.45) * board.cell_px
	var wait := total * 0.22
	var run := total * 0.78
	friend.act("tremble", total * 0.6)
	board.spawn("sweat", friend_at, friend_at, total * 0.55)
	actor.move_to(board.cell_position(goal_cell), run, "rescue", wait,
			front - Vector2(0.5, 0.5) * board.cell_px)
	board.spawn("run_dust", start, front, run * 0.75, wait)
	board.spawn("dash_trail", start, front, run * 0.75, wait)
	var land := wait + run * 0.55
	board.spawn("impact", front, front + Vector2(0, board.cell_px * 0.25), total * 0.3, land)
	board.spawn("bark_text", front, front, total * 0.7, land, "Gâu!")
