extends PanelContainer
class_name ShopItem

## ShopItem — Mağazadaki tek bir öğe

signal purchase_requested(item_id: String, currency: String)

@onready var _icon = $Icon
@onready var _title = $Title
@onready var _description = $Description
@onready var _price = $PriceRow/PriceLabel
@onready var _btn_buy = $BtnBuy

var _item_data: Dictionary = {}
var _currency_type: String = ""

func setup(pkg: Dictionary, currency_type: String) -> void:
	_currency_type = currency_type
	
	_title.text = pkg.get("name", "Item")
	# _icon.texture = load(pkg.get("icon", ""))
	_description.text = pkg.get("description", "")
	
	if pkg.has("bonus"):
		_title.text += " (+%d%% BONUS)" % pkg.bonus
	
	# Set price
	var price_text = "$%.2f" % pkg.get("price_usd", 0.99)
	_price.text = price_text
	
	# Store data
	_item_data = pkg

func _on_buy_pressed() -> void:
	# In a real game, this would trigger IAP
	# For now, simulate purchase
	var pkg = _item_data
	var currency = _currency_type
	
	if currency == "coins":
		# Simulate coin purchase
		GameState.instance.add_coins(_item_data.get("coins", 0))
		if _item_data.has("gold"):
			GameState.instance.add_gold(_item_data.get("gold", 0))
		emit_signal("purchase_requested", _item_data.id, "coins", _item_data.get("coins", 0))
	elif currency == "gold":
		GameState.instance.add_gold(_item_data.get("gold", 0))
		emit_signal("purchase_requested", _item_data.id, "gold", _item_data.get("gold", 0))