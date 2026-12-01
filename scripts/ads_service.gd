extends Node
## Reklam politikasi tek noktada tutulur. Canli reklam icin Android Ad SDK eklentisi
## ve reklam birimi kimlikleri eklenene kadar guvenli sekilde reklam gostermez.

signal ad_requested(format: String)
signal ad_unavailable(format: String)
signal rewarded_earned

const INTERSTITIAL_EVERY_COMPLETIONS: int = 5

var completed_missions: int = 0
var interstitials_enabled: bool = true
var rewarded_ads_enabled: bool = true
var _adapter: Object = null


func _ready() -> void:
	# SDK'ler farkli singleton/metot adlari kullandigindan proje bilerek bir adaptore
	# bagimsizdir. Android eklentisi eklendikten sonra adapter burada atanabilir.
	pass


func mission_completed() -> void:
	completed_missions += 1
	if interstitials_enabled and completed_missions % INTERSTITIAL_EVERY_COMPLETIONS == 0:
		_request("interstitial")


func request_rewarded() -> bool:
	if not rewarded_ads_enabled:
		return false
	return _request("rewarded")


func is_rewarded_available() -> bool:
	return _adapter != null and _adapter.has_method("show_rewarded")


func attach_adapter(adapter: Object) -> void:
	_adapter = adapter
	if _adapter.has_signal("rewarded_earned"):
		var callback := Callable(self, "_forward_rewarded_earned")
		if not _adapter.is_connected("rewarded_earned", callback):
			_adapter.connect("rewarded_earned", callback)


func _forward_rewarded_earned() -> void:
	rewarded_earned.emit()


func _request(format: String) -> bool:
	if _adapter == null:
		ad_unavailable.emit(format)
		return false
	var method_name := "show_interstitial" if format == "interstitial" else "show_rewarded"
	if not _adapter.has_method(method_name):
		ad_unavailable.emit(format)
		return false
	ad_requested.emit(format)
	_adapter.call(method_name)
	return true

