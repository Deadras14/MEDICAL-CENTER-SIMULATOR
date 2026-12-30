class_name SupplierCatalogScreenUI
extends VBoxContainer
## Fictional supplier catalog & purchase order creation UI with PHP cost preview.

@onready var supplier_option: OptionButton = $TopRow/SupplierOption
@onready var item_option: OptionButton = $TopRow/ItemOption
@onready var qty_spin: SpinBox = $TopRow/QtySpin
@onready var order_btn: Button = $TopRow/OrderBtn
@onready var po_list: ItemList = $POList
@onready var action_row: HBoxContainer = $ActionRow
@onready var arrive_btn: Button = $ActionRow/ArriveBtn
@onready var cancel_btn: Button = $ActionRow/CancelBtn
@onready var status_lbl: Label = $StatusLabel

var _ph_mgr: PharmacyManager = null
var _supplier_ids: Array[String] = []
var _item_ids: Array[String] = []
var _po_ids: Array[String] = []


func _ready() -> void:
	order_btn.pressed.connect(_on_create_order)
	arrive_btn.pressed.connect(_on_simulate_arrival)
	cancel_btn.pressed.connect(_on_cancel_po)


func bind_manager(ph_mgr: PharmacyManager) -> void:
	_ph_mgr = ph_mgr
	refresh()


func refresh() -> void:
	if _ph_mgr == null or supplier_option == null:
		return
	var prev_sup := supplier_option.selected
	supplier_option.clear()
	_supplier_ids.clear()
	for s in _ph_mgr.sup_mgr.get_all_suppliers(true):
		_supplier_ids.append(s.supplier_id)
		supplier_option.add_item("%s (Min ₱%d)" % [s.display_name, s.minimum_order_php])
	if prev_sup >= 0 and prev_sup < _supplier_ids.size():
		supplier_option.selected = prev_sup

	var prev_item := item_option.selected
	item_option.clear()
	_item_ids.clear()
	for it in _ph_mgr.inv_mgr.get_all_items():
		_item_ids.append(it.sku)
		item_option.add_item("%s — ₱%d" % [it.display_name, it.purchase_cost_php])
	if prev_item >= 0 and prev_item < _item_ids.size():
		item_option.selected = prev_item

	po_list.clear()
	_po_ids.clear()
	for po in _ph_mgr.po_mgr.get_all_orders():
		_po_ids.append(po.purchase_order_id)
		po_list.add_item("%s | %s | ₱%d | [%s]" % [po.purchase_order_id, po.supplier_name, po.total_cost_php, po.get_status_label()])


func _on_create_order() -> void:
	if _ph_mgr == null or _supplier_ids.is_empty() or _item_ids.is_empty():
		return
	var sid := _supplier_ids[clampi(supplier_option.selected, 0, _supplier_ids.size() - 1)]
	var iid := _item_ids[clampi(item_option.selected, 0, _item_ids.size() - 1)]
	var qty := int(qty_spin.value)
	var res := _ph_mgr.create_and_dispatch_po(sid, [{"item_id": iid, "quantity": qty}])
	status_lbl.text = "Created %s — Delivery scheduled!" % (res["po"] as PurchaseOrderData).purchase_order_id if res["ok"] else str(res["error"])
	refresh()


func _on_simulate_arrival() -> void:
	var sel := po_list.get_selected_items()
	if sel.is_empty() or _ph_mgr == null:
		return
	var po := _ph_mgr.po_mgr.get_order(_po_ids[sel[0]])
	if po == null or po.delivery_id.is_empty():
		status_lbl.text = "No delivery scheduled for selected PO."
		return
	var res := _ph_mgr.del_mgr.simulate_arrival(po.delivery_id)
	status_lbl.text = "Delivery %s arrived at Receiving!" % po.delivery_id if res["ok"] else str(res["error"])
	refresh()


func _on_cancel_po() -> void:
	var sel := po_list.get_selected_items()
	if sel.is_empty() or _ph_mgr == null:
		return
	var res := _ph_mgr.po_mgr.cancel_order(_po_ids[sel[0]])
	status_lbl.text = "Purchase order cancelled & refunded." if res["ok"] else str(res["error"])
	refresh()
