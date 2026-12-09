extends AcceptDialog
class_name ShopPanel

## ShopPanel — Coin & Gold mağazası, paketler, satın alma

signal purchase_completed(item_id: String, currency: String, amount: int)

@onready var _coins_tab = $Panel/Tabs/CoinsTab
@onready var _coins_list = $Panel/Tabs/CoinsTab/CoinsScroll/CoinsList
@onready var _gold_list = $Panel/Tabs/GemsTab/GoldScroll/GoldList
@onready var _packs_list = $Panel/Tabs/PacksTab/PacksScroll/PacksList
@onready var _coins_label = $Panel/TitleBar/CurrencyDisplay/CoinsLabel
@onready var _gold_label = $Panel/TitleBar/CurrencyDisplay/GoldLabel
@onready var _btn_close = $Panel/TitleBar/BtnClose

var _coin_packages: Array[Dictionary] = [
	{"id": "coins_small", "name": "Starter Pack", "coins": 5000, "price_usd": 0.99, "gold": 0, "icon": "pack_small", "popular": false},
	{"id": "coins_medium", "name": "Racer Pack", "coins": 15000, "price_usd": 2.99, "gold": 10, "icon": "pack_medium", "popular": true, "bonus": "BEST VALUE"},
	{"id": "coins_large", "name": "Pro Pack", "coins": 40000, "price_usd": 7.99, "gold": 30, "icon": "pack_large", "popular": false},
	{"id": "coins_mega", "name": "Legend Pack", "coins": 100000, "price_usd": 19.99, "gold": 100, "icon": "pack_mega", "popular": false},
]

var _gold_packages: Array[Dictionary] = [
	{"id": "gold_small", "name": "Gold Pouch", "gold": 50, "price_usd": 0.99, "icon": "gold_small"},
	{"id": "gold_medium", "name": "Gold Vault", "gold": 150, "price_usd": 2.99, "bonus": 20, "icon": "gold_medium", "popular": true},
	{"id": "gold_large", "name": "Gold Treasury", "gold": 500, "price_usd": 9.99, "bonus": 100, "icon": "gold_large"},
	{"id": "gold_mega", "name": "Gold Fortune", "gold": 1200, "price_usd": 24.99, "bonus": 300, "icon": "gold_mega"},
]

var _packs: Array[Dictionary] = [
	{"id": "starter_pack", "name": "Starter Pack", "description": "Perfect for new racers", "coins": 10000, "gold": 50, "cars": ["hatch"], "price_usd": 4.99, "icon": "pack_starter"},
	{"id": "drift_pack", "name": "Drift Master", "description": "Tuned for sideways", "coins": 25000, "gold": 100, "cars": ["police"], "price_usd": 12.99, "icon": "pack_drift"},
	{"id": "legend_pack", "name": "Legend Bundle", "description": "All cars + max upgrades", "coins": 100000, "gold": 500, "cars": ["sport", "hatch", "police"], "price_usd": 49.99, "icon": "pack_legend"},
]

func _ready() -> void:
	_populate_coins_tab()
	_populate_gold_tab()
	_populate_packs_tab()
	_update_currency_display()
	
	if GameState.instance:
		GameState.instance.currency_changed.connect(_on_currency_changed)

func _populate_coins_tab() -> void:
	for child in _coins_list.get_children():
		child.queue_free()
	
	for pkg in _coin_packages:
		var item = _create_shop_item(pkg, "coins")
		_coins_list.add_child(item)

func _populate_gold_tab() -> void:
	for child in _gold_list.get_children():
		child.queue_free()
	
	for pkg in _gold_packages:
		var item = _create_shop_item(pkg, "gold")
		_gold_list.add_child(item)

func _populate_packs_tab() -> void:
	for child in _packs_list.get_children():
		child.queue_free()
	
	for pkg in _packs:
		var item = _create_pack_item(pkg)
		_packs_list.add_child(item)

func _update_currency_display() -> void:
	if GameState.instance:
		%_coins_label.text = format_number(GameState.instance.coins)
		%_gold_label.text = str(GameState.instance.gold)

func _on_currency_changed(coins: int, gold: int) -> void:
	if _coins_label:
		_coins_label.text = format_number(coins)
	if _gold_label:
		_gold_label.text = str(gold)

func format_number(num: int) -> String:
	var str = str(num)
	var result = ""
	for i in range(str.length()):
		if i > 0 and (str.length() - i) % 3 == 0:
			result += ","
		result += str[i]
	return result

func _create_shop_item(pkg: Dictionary, currency_type: String) -> Control:
	var item_scene = preload("res://Scenes/UI/ShopItem.tscn")
	var item = item_scene.instantiate()
	
	var script = item.get_script_instance()
	if script:
		script.setup(pkg, currency_type)
	
	return item

func _create_pack_item(pkg: Dictionary) -> Control:
	var item_scene = preload("res://Scenes/UI/ShopItem.tscn")
	var item = item_scene.instantiate()
	
	var script = item.get_script_instance()
	if script:
		script.setup(pkg, "pack")
	
	return item