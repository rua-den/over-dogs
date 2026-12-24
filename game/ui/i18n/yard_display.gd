extends RefCounted
## Render UI descriptions at their source template, never localize inserted dog names.
static func goal(player: Player, value: Dictionary) -> String:
	if OdLocale.language == "vi":
		return value.text
	if value.kind == "done":
		return OdLocale.text("Cả đội đã tới cấp cao nhất.")
	var dog_name: String = player.dog_name(value.dog)
	if value.missing == 0:
		return OdLocale.text("đủ cơm để %s lên cấp %d", [dog_name, value.level])
	return OdLocale.text("còn %s cơm nữa là %s lên cấp %d", [Player.group(value.missing), dog_name, value.level])


static func hint(result: Dictionary) -> String:
	if OdLocale.language == "vi" or not result.has("display"):
		return result.text
	var details: Dictionary = result.display
	if details.kind == "swap":
		return OdLocale.text("Thử đổi chỗ: %s với %s", details.names)
	if details.kind == "level":
		return OdLocale.text("Đổi chỗ chưa đủ. Thử nâng %s lên cấp %d", [details.name, details.level])
	@warning_ignore("integer_division")
	var rows: int = int(details.to) / 5 - int(details.from) / 5
	var columns: int = int(details.to) % 5 - int(details.from) % 5
	var parts: Array[String] = []
	if rows != 0:
		parts.append(OdLocale.text("%s %d hàng", [OdLocale.text("lùi" if rows > 0 else "lên"), absi(rows)]))
	if columns != 0:
		parts.append(OdLocale.text("sang %s %d ô", [OdLocale.text("phải" if columns > 0 else "trái"), absi(columns)]))
	return OdLocale.text("Thử đổi chỗ: %s %s", [details.name, ", ".join(parts)])
