extends RefCounted

## Match menu rows independently of their clickable label widths.
static func button_at(y: float, buttons: Array[Button], allow_disabled := false) -> int:
	var match_index := -1
	var closest := INF
	for i in range(buttons.size()):
		var button := buttons[i]
		if not button.is_visible_in_tree() or (button.disabled and not allow_disabled):
			continue
		var row := button.get_global_rect()
		var distance := absf(y - row.get_center().y)
		if contains_y(row, y) and distance < closest:
			closest = distance
			match_index = i
	return match_index

static func contains_y(row: Rect2, y: float) -> bool:
	return y >= row.position.y and y < row.end.y
