extends RefCounted
## Narrative interpretation of the household record; independent of difficulty and combat.
const KEY := "stefan_household"

static func classify(record: Dictionary) -> String:
	match str(record.get("stage", "")):
		"ignored": return "ignored"
		"abandoned": return "abandoned"
		"complete":
			if str(record.get("frida", "")) == "safe" and str(record.get("brother", "")) == "safe" and str(record.get("stefan", "")) == "safe":
				return "family_safe"
			return "partial"
		"": return "not_recorded"
		_: return "in_progress"

static func community_note(record: Dictionary) -> String:
	match classify(record):
		"family_safe":
			return "NEIGHBOURHOOD NEWS: Word is spreading that Stefan and his family received help."
		"partial":
			return "NEIGHBOURHOOD NEWS: Stefan's family received assistance. Some are still recovering."
		"abandoned":
			return "NEIGHBOURHOOD NEWS: The situation at Stefan's home remains unresolved."
		"ignored":
			return "NEIGHBOURHOOD NEWS: No confirmed update from Stefan's household."
		_: return ""

static func aftercare_note(record: Dictionary) -> String:
	var result := classify(record)
	if result not in ["family_safe", "partial"]:
		return ""
	if bool(record.get("rewarded", false)):
		return "The family shared a meal with Saafiya."
	if bool(record.get("meal_declined", false)):
		return "Saafiya declined the family's invitation for now."
	return "Some family members need further care." if result == "partial" else "The family is safe."
