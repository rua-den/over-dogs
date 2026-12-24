extends SceneTree
## Bot-only deterministic audit. Carries canonical rewards on a fixed local clock; not a natural progression run.
## Replay the same script against both pinned checkouts to compare every event, result and final actor state.
const Pacing := preload("res://tools/balance/pacing.gd")
const LAYOUTS := [[22,16,18,25,29], [20,16,18,26,28], [16,18,15,25,29]]

func _init() -> void:
	var p := Player.new(Player.default_state(),func() -> String:return "2026-12-24")
	p.claim_daily()
	var per_stage: Array[String] = []
	var total_ticks := 0
	for stage_id: int in range(1,77):
		Pacing.spend(p,{})
		var squad := p.squad_for_stage(stage_id)
		var lines: Array[String] = []
		for layout: Array in LAYOUTS:
			var formation: Array[int] = []
			formation.assign(layout.slice(0,squad.size()))
			var b := DogBattle.create(Progression.stage_for_battle(stage_id),formation,squad,Progression.foe_pm(stage_id))
			if b == null:
				printerr("Invalid fixture ",stage_id)
				quit(1)
				return
			b.run()
			var final_stats: Array = []
			for u: DogUnit in b.units:
				final_stats.append([u.id,u.roster_id,u.hp,u.cell,u.gauge,u.acts])
			lines.append(JSON.stringify([b.events,b.result(),b.hold_ms,final_stats]).sha256_text())
			total_ticks += b.tick
		per_stage.append("|".join(lines).sha256_text())
		print("STAGE ",stage_id," ",per_stage.back())
		if not p.claim_stage(stage_id).ok:
			printerr("Invalid prior stage receipt ",stage_id)
			quit(1)
			return
		if stage_id == 60:
			p.see("epilogue:vet-sang-sau-gieng-co")
	print("FIRST20 ", "|".join(per_stage.slice(0,20)).sha256_text())
	print("STAGE76 ",per_stage[75])
	print("ALL76 228 battles, ",total_ticks," ticks: ","|".join(per_stage).sha256_text())
	quit(0)
