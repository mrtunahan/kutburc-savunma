extends Node
## Google Play Billing adapter seam. A billing plugin can be attached without
## changing the game UI or the permanent-upgrade economy.

signal purchase_completed(product_id: String)
signal purchase_unavailable(product_id: String)

var _adapter: Object = null


func is_available() -> bool:
	return _adapter != null and _adapter.has_method("purchase")


func localized_price(product_id: String) -> String:
	if _adapter != null and _adapter.has_method("localized_price"):
		return str(_adapter.call("localized_price", product_id))
	return "Fiyat Play Store'dan alinacak"


func purchase_product(product_id: String) -> bool:
	if not is_available():
		purchase_unavailable.emit(product_id)
		return false
	_adapter.call("purchase", product_id)
	return true


func attach_adapter(adapter: Object) -> void:
	_adapter = adapter
	if _adapter.has_signal("purchase_completed"):
		var callback := Callable(self, "_forward_purchase_completed")
		if not _adapter.is_connected("purchase_completed", callback):
			_adapter.connect("purchase_completed", callback)


func _forward_purchase_completed(product_id: String) -> void:
	purchase_completed.emit(product_id)
