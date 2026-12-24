class_name Exchange
extends RefCounted
## Provisional local-game shop prices. No external currency, random prize or
## inventory for hats (no wearable hat asset/slot yet). Quote and receipt are
## pure data; Player is the only state writer.
const PRICE_SHARD := 10
const PRICE_STONE := 20
const STONE_GAIN := 5
const TREAT_PER_SHARD := 1

## Snapshot exact payment and receiving balances; old quotes cannot be reused
## after a successful exchange. Intents are one unit only, never arbitrary sums.
static func quote(state: Dictionary, kind: String, id: String = "") -> Dictionary:
	var out := {"ok": false, "reason": "unknown"}
	if int(state.claimed) < 2:
		out.reason = "locked"
		return out
	var cost: int
	var key: String
	var gain: int
	var received: int
	var star := 0
	match kind:
		"shard", "treat":
			if not state.dogs.has(id) or GameData.dog(id).is_empty():
				out.reason = "not_owned"
				return out
			star = int(state.dogs[id].star)
			received = int(state.shards.get(id, 0))
			var need := 0
			for s: int in range(star, int(GameData.economy().growth.max_star)):
				need += Progression.star_cost(s)
			if received >= need or received >= Player.CAP:
				out.reason = "max"
				return out
			key = "coins" if kind == "shard" else "treats"
			cost = PRICE_SHARD if kind == "shard" else TREAT_PER_SHARD
			gain = 1
		"stone":
			if not id.is_empty():
				return out
			key = "coins"
			cost = PRICE_STONE
			gain = STONE_GAIN
			received = int(state.stone)
			if received > Player.CAP - gain:
				out.reason = "max"
				return out
		_:
			return out
	var have := int(state[key])
	if have < cost:
		out.reason = "coins" if key == "coins" else "treats"
		return out
	return {"ok":true,"reason":"","kind":kind,"dog":id,"currency":key,"cost":cost,
		"gain":gain,"balance":have,"received":received,"star":star}


static func verify(state: Dictionary, requested: Dictionary) -> Dictionary:
	var unavailable := {"ok":false,"reason":"quote_stale"}
	if requested.get("kind") is not String or requested.get("dog") is not String:
		return unavailable
	var actual := quote(state, requested.kind, requested.dog)
	if not actual.ok:
		return actual
	return actual if actual == requested else unavailable
