class_name InventoryScreenUI
extends VBoxContainer
## Searchable, filterable, sortable fictional pharmacy inventory screen with item detail & stock adjustment.

@onready var search_input: LineEdit = $FilterRow/SearchInput
@onready var status_filter: OptionButton = $FilterRow/StatusFilter
@onready var sort_option: OptionButton = $FilterRow/SortOption
@onready var item_list: ItemList = $BodyRow/ItemList
@onready var detail_text: RichTextLabel = $BodyRow/DetailCol/DetailText
@onready var damage_btn: Button = $BodyRow/DetailCol/ActionRow/DamageBtn

var _ph_mgr: PharmacyManager = null
var _displayed_skus: Array[String] = []
var _selected_sku: String = ""


func _ready() -> void:
	status_filter.clear()
	status_filter.add_item("All Stock", 0)
	status_filter.add_item("Available", 1)
	status_filter.add_item("Low Stock", 2)
	status_filter.add_item("Out of Stock", 3)

	sort_option.clear()
	sort_option.add_item("Sort: Name", 0)
	sort_option.add_item("Sort: Available Qty", 1)
	sort_option.add_item("Sort: Cost (PHP)", 2)

	search_input.text_changed.connect(func(_t: String) -> void: refresh())
	status_filter.item_selected.connect(func(_i: int) -> void: refresh())
	sort_option.item_selected.connect(func(_i: int) -> void: refresh())
	item_list.item_selected.connect(_on_item_selected)
	damage_btn.pressed.connect(_on_mark_damaged)


func bind_manager(ph_mgr: PharmacyManager) -> void:
	_ph_mgr = ph_mgr
	refresh()


func refresh() -> void:
	if _ph_mgr == null or item_list == null:
		return
	var q := search_input.text.strip_edges().to_lower()
	var sf := status_filter.selected
	var items := _ph_mgr.inv_mgr.get_all_items()
	var filtered: Array[InventoryItemData] = []
	for it in items:
		if not q.is_empty():
			if not it.display_name.to_lower().contains(q) and not it.sku.to_lower().contains(q):
				continue
		var st := it.get_stock_status_label()
		if sf == 1 and st != "AVAILABLE":
			continue
		if sf == 2 and st != "LOW_STOCK":
			continue
		if sf == 3 and st != "OUT_OF_STOCK":
			continue
		filtered.append(it)

	match sort_option.selected:
		0:
			filtered.sort_custom(func(a: InventoryItemData, b: InventoryItemData) -> bool: return a.display_name < b.display_name)
		1:
			filtered.sort_custom(func(a: InventoryItemData, b: InventoryItemData) -> bool: return a.get_available_stock() > b.get_available_stock())
		2:
			filtered.sort_custom(func(a: InventoryItemData, b: InventoryItemData) -> bool: return a.purchase_cost_php < b.purchase_cost_php)

	item_list.clear()
	_displayed_skus.clear()
	for it in filtered:
		_displayed_skus.append(it.sku)
		item_list.add_item("%s | %s — Avail: %d (Min %d) [%s]" % [it.sku, it.display_name, it.get_available_stock(), it.min_stock_level, it.get_stock_status_label()])

	if not _selected_sku.is_empty():
		_show_detail(_selected_sku)


func _on_item_selected(idx: int) -> void:
	if idx < 0 or idx >= _displayed_skus.size():
		return
	_selected_sku = _displayed_skus[idx]
	_show_detail(_selected_sku)


func _show_detail(sku: String) -> void:
	var it := _ph_mgr.inv_mgr.get_item(sku)
	if it == null:
		detail_text.text = "Select an item to inspect details."
		return
	var batches := _ph_mgr.inv_mgr.batch_mgr.get_batches_for_item(sku, false)
	var blines: Array[String] = []
	for b in batches:
		var exp_s := ("Day %d" % b.expiration_day) if b.expiration_day > 0 else "No Exp"
		blines.append("  • %s: %d rem (%d res) | %s | %s" % [b.batch_id, b.remaining_quantity, b.reserved_quantity, exp_s, b.get_status_label()])
	detail_text.text = (
		"[b]%s[/b] (%s)\nCategory: %s | Brand: %s\n"
		+ "Total: [b]%d[/b] | Reserved: [b]%d[/b] | Available: [b]%d[/b]\n"
		+ "Min Stock: %d | Reorder Qty: %d\n"
		+ "Purchase Cost: ₱%d | Est. Value: ₱%d\n"
		+ "Location: %s (%s)\n\n[b]Batches (%d):[/b]\n%s"
	) % [
		it.display_name, it.sku, it.get_category_label(), it.brand_label,
		it.total_stock, it.reserved_stock, it.get_available_stock(),
		it.min_stock_level, it.reorder_quantity,
		it.purchase_cost_php, it.selling_value_php,
		it.default_location_id, it.get_storage_class_label(),
		batches.size(), "\n".join(blines) if not blines.is_empty() else "  (No batches)",
	]


func _on_mark_damaged() -> void:
	if _ph_mgr == null or _selected_sku.is_empty():
		return
	var res := _ph_mgr.inv_mgr.adjust_stock_down(_selected_sku, 1, InventoryTransactionData.TransactionType.STOCK_DAMAGED, "Manual damaged unit write-off", "PLAYER")
	if res["ok"]:
		refresh()
