extends RefCounted

const History = preload("res://data/world_history.json")
const Week = preload("res://scripts/harbour_week.gd")
const MONTHS := ["January","February","March","April","May","June","July","August","September","October","November","December"]
const SECONDS_PER_DAY := 86400
static var opening_epoch := Time.get_unix_time_from_datetime_string(str(History.data.opening_date)+"T00:00:00")

static func date_parts(night: int) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(opening_epoch + (maxi(1,night)-1)*SECONDS_PER_DAY)

static func night_for_date(year: int, month: int, day: int) -> int:
	var midnight := Time.get_unix_time_from_datetime_string("%04d-%02d-%02dT00:00:00" % [year,month,day])
	return floori(float(midnight-opening_epoch)/SECONDS_PER_DAY)+1

static func date_for_night(night: int, include_year := true) -> String:
	var date := date_parts(night)
	var day_and_month := "%d %s" % [date.day,MONTHS[date.month-1]]
	return "%s %d" % [day_and_month,date.year] if include_year else day_and_month

static func weekday_date(night: int, include_year := true) -> String:
	return "%s · %s" % [Week.DAYS[Week.weekday(maxi(1,night))],date_for_night(night,include_year)]

static func archive() -> Dictionary:
	return History.data.gazette

static func bar_history(site: String) -> Dictionary:
	return History.data.bar_history.get(site,{})

static func town_history(site: String) -> Dictionary:
	return History.data.town_history.get(site,{})
