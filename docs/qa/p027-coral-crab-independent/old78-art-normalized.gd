extends SceneTree
## Independent non-shipping oracle; 3 seeded formation cases for every old stage.
## claim_stage is deliberate fixture progression, NOT evidence of natural wins.
const Pacing := preload("res://tools/balance/pacing.gd")
const LAYOUTS := [[22,16,18,25,29],[20,16,18,26,28],[16,18,15,25,29]]
func _init() -> void:
	quit(0 if check() else 1)
func check() -> bool:
	var p := Player.new(Player.default_state(),func() -> String: return "2026-12-27")
	p.claim_daily()
	var rows := PackedStringArray()
	var total_ticks := 0
	var cases := 0
	var wins := 0
	for n in range(1,79):
		Pacing.spend(p,{})
		var sq := p.squad_for_stage(n)
		var stage := Progression.stage_for_battle(n)
		var coeff := Progression.foe_pm(n)
		# Normalize only exact two approved ordinary crab presentation fields in oracle input.
		# The real candidate stage and every actual DogBattle actor remain unmodified.
		var normalized:=stage.duplicate(true)
		for foe:Dictionary in normalized.foes:
			if foe.id=="cua-dong":
				if foe.art!="cua-dong":printerr("FAIL actual candidate regular Cua dong art");return false
				foe.art="kiln-crab"
			if foe.id=="cua-san-ho":
				if foe.art!="cua-san-ho":printerr("FAIL actual candidate regular Cua San Ho art");return false
				foe.art="kiln-crab"
		var stage_hashes := PackedStringArray()
		for layout: Array in LAYOUTS:
			var f: Array[int]=[]
			f.assign(layout.slice(0,sq.size()))
			var b := DogBattle.create(stage,f,sq,coeff)
			if b == null:
				printerr("INVALID_FIXTURE ",n," ",f)
				return false
			for u:DogUnit in b.units:
				if u.roster_id=="cua-dong" and u.art!="cua-dong":printerr("FAIL candidate regular Cua dong actor identity");return false
				if u.roster_id=="cua-san-ho" and u.art!="cua-san-ho":printerr("FAIL candidate coral actor identity");return false
				if u.roster_id in ["cua-da","cua-gom","cua-sat"] and u.art!="kiln-crab":printerr("FAIL old crab boss/original identity");return false
			var chain: String = JSON.stringify([sq,normalized,coeff,f]).sha256_text()
			while b.outcome == "" and b.tick < 300:
				b.step()
				var state := []
				for u: DogUnit in b.units:
					state.append([u.id,u.roster_id,u.cell,u.hp,u.gauge,u.shield,u.acts,u.facing,u.windup,u.mark_turns,u.focus,u.charge,u.skill_used,u.stat_damage,u.stat_taken,u.stat_healed,u.stat_shielded,u.set_canh,u.set_san,u.magnet_armed,u.gust_next])
				chain=(chain+JSON.stringify([b.tick,b.hold_ms,b.stakes,state])).sha256_text()
			if b.outcome == "":
				printerr("UNEXPECTED_UNSET_OUTCOME ",n)
				return false
			if b.outcome == "won": wins += 1
			stage_hashes.append((chain+JSON.stringify([b.events,b.result()])).sha256_text())
			total_ticks += b.tick
			cases += 1
		var claim := p.claim_stage(n)
		if not claim.ok:
			printerr("INVALID_RECEIPT ",n," ",claim)
			return false
		var h := ("|".join(stage_hashes)+JSON.stringify([claim,p.state])).sha256_text()
		print("OLD78_STAGE ",n," ",h)
		rows.append(h)
		if n == 60:
			p.see("epilogue:vet-sang-sau-gieng-co")
	print("OLD78_SUMMARY stages=",rows.size()," battles=",cases," won=",wins," lost=",cases-wins," ticks=",total_ticks," all_sha256=","|".join(rows).sha256_text())
	return rows.size()==78 and cases==234
