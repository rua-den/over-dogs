extends RefCounted
## Display-only rescue beats. The economy table owns when a dog arrives; campaign
## progress and the saved acknowledgement decide whether that moment can be revisited.
const BEATS := {
	"dom": ["Đốm chạy dọc lối đèn, đợi từng chân bước qua.", "Đến sân, nó dừng cạnh bát cơm còn ấm."],
	"xoay": ["Xoáy nhảy phóc qua bao thóc cuối kho.", "Đến cửa, nó ngoái lại. Đủ cả đàn mới đi."],
	"bong": ["Mái chòi dột. Bông nằm trên ổ rơm khô.", "Nghe tiếng chân ngoài cửa, nó xích vào trong."],
	"xu": ["Xù trượt chân trên bậc rêu, liền cúi chào.", "Thấy cả đàn vẫy đuôi, nó cúi chào lần nữa."],
}


static func _earned(player: Player, arrival: Dictionary) -> bool:
	return int(player.state.claimed) >= int(arrival.stage) and player.state.dogs.has(arrival.dog) \
		and player.arrival_id(arrival.dog) == arrival.dog and not GameData.dog(arrival.dog).is_empty()


## The entry cinematic may run before acknowledgement, including a recovered save.
static func arrival_lines(player: Player, dog: String) -> Array[String]:
	var lines: Array[String] = []
	if not BEATS.has(dog):
		return lines
	for arrival: Dictionary in GameData.economy().arrivals:
		if arrival.dog == dog and _earned(player, arrival):
			lines.assign(BEATS[dog])
			break
	return lines


## Never infer a rescue from a loan, preview tile, or an unread/newer save.
static func retrospective(player: Player, stage: int) -> Dictionary:
	for arrival: Dictionary in GameData.economy().arrivals:
		if int(arrival.stage) != stage or not BEATS.has(arrival.dog):
			continue
		if not _earned(player, arrival) or not player.state.seen.has("story:" + str(arrival.dog)):
			return {}
		var lines: Array[String] = []
		lines.assign(BEATS[arrival.dog])
		return {"dog": str(arrival.dog), "lines": lines}
	return {}
