# Titre: System Date
# Auteur: Kayros Steelhand (Louan Baconnier)

extends Node


enum SeasonalEvent { NONE, NEW_YEAR, VALENTINES, EASTER, SUMMER, HALLOWEEN, CHRISTMAS }


func get_date() -> Dictionary:
	return Time.get_datetime_dict_from_system(false)


func get_date_string() -> String:
	var date := get_date()
	return "%04d-%02d-%02d" % [date.year, date.month, date.day]


func is_date_in_range(start_day: int, start_month: int, end_day: int, end_month: int) -> bool:
	var today: Dictionary = Time.get_date_dict_from_system()
	var current: int = today.month * 100 + today.day
	var start: int = start_month * 100 + start_day
	var end: int = end_month * 100 + end_day

	if start <= end:
		return current >= start and current <= end
	else:
		return current >= start or current <= end


func is_event_active(event_id: StringName) -> bool:
	if event_id.is_empty():
		return true
	match event_id:
		&"new_year": return is_date_in_range(1, 1, 7, 1)
		&"valentines": return is_date_in_range(10, 2, 16, 2)
		&"easter": return is_date_in_range(20, 3, 20, 4)
		&"summer": return is_date_in_range(20, 6, 31, 8)
		&"halloween": return is_date_in_range(25, 10, 2, 11)
		&"christmas": return is_date_in_range(20, 12, 5, 1)
	return false


func is_seasonal_event(event: SeasonalEvent) -> bool:
	match event:
		SeasonalEvent.NONE: return true
		SeasonalEvent.NEW_YEAR: return is_event_active(&"new_year")
		SeasonalEvent.VALENTINES: return is_event_active(&"valentines")
		SeasonalEvent.EASTER: return is_event_active(&"easter")
		SeasonalEvent.SUMMER: return is_event_active(&"summer")
		SeasonalEvent.HALLOWEEN: return is_event_active(&"halloween")
		SeasonalEvent.CHRISTMAS: return is_event_active(&"christmas")
	return false


# Easter time calculator by Gemini
func is_easter_event(days_before: int = 7, days_after: int = 7) -> bool:
	var today: Dictionary = Time.get_date_dict_from_system()
	var year: int = today.year
	
	# Anonymous Gregorian algorithm for Easter Sunday
	var a: int = year % 19
	var b: int = year / 100
	var c: int = year % 100
	var d: int = b / 4
	var e: int = b % 4
	var f: int = (b + 8) / 25
	var g: int = (b - f + 1) / 3
	var h: int = (19 * a + b - d - g + 15) % 30
	var i: int = c / 4
	var k: int = c % 4
	var l: int = (32 + 2 * e + 2 * i - h - k) % 7
	var m: int = (a + 11 * h + 22 * l) / 451
	var easter_month: int = (h + l - 7 * m + 114) / 31
	var easter_day: int = ((h + l - 7 * m + 114) % 31) + 1
	
	# Convert dates to Unix timestamps to easily add/subtract days
	var easter_unix: int = Time.get_unix_time_from_datetime_dict({
		"year": year, "month": easter_month, "day": easter_day
	})
	var today_unix: int = Time.get_unix_time_from_datetime_dict({
		"year": year, "month": today.month, "day": today.day
	})
	
	var sec_per_day: int = 86400
	return today_unix >= (easter_unix - days_before * sec_per_day) \
		and today_unix <= (easter_unix + days_after * sec_per_day)


func get_active_event() -> SeasonalEvent:
	if is_date_in_range(30, 12, 1, 1):
		return SeasonalEvent.NEW_YEAR
	elif is_date_in_range(7, 2, 18, 2):
		return SeasonalEvent.VALENTINES
	elif is_easter_event(7, 7):
		return SeasonalEvent.EASTER
	elif is_date_in_range(15, 6, 15, 7):
		return SeasonalEvent.SUMMER
	elif is_date_in_range(15, 10, 3, 11):
		return SeasonalEvent.HALLOWEEN
	elif is_date_in_range(10, 12, 26, 12):
		return SeasonalEvent.CHRISTMAS
	
	return SeasonalEvent.NONE
