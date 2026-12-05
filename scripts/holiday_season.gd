extends RefCounted

const REWARDS := {"santa": 2, "elf": 6}
const FINAL_GOAL := 6
const OPENING_DAY := 21
const CLOSING_DAY := 15
const DATES := "%d декабря — %d января" % [OPENING_DAY, CLOSING_DAY]


static func includes_date(month: int, day: int) -> bool:
	return (month == 12 and day >= OPENING_DAY and day <= 31) or (month == 1 and day >= 1 and day <= CLOSING_DAY)


static func is_open() -> bool:
	var date := Time.get_date_dict_from_system()
	return includes_date(date["month"], date["day"])
