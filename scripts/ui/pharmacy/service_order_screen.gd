class_name ServiceOrderScreenUI
extends VBoxContainer
## Pharmacy service orders, pharmacist assignment, package preparation, and patient handover UI.

@onready var order_list: ItemList = $OrderList
@onready var assign_btn: Button = $BtnRow/AssignBtn
@onready var prepare_btn: Button = $BtnRow/PrepareBtn
@onready var handover_btn: Button = $BtnRow/HandoverBtn
@onready var cancel_btn: Button = $BtnRow/CancelBtn
@onready var status_lbl: Label = $StatusLabel

var _ph_mgr: PharmacyManager = null
var _order_ids: Array[String] = []


func _ready() -> void:
	assign_btn.pressed.connect(_on_assign)
	prepare_btn.pressed.connect(_on_prepare)
	handover_btn.pressed.connect(_on_handover)
	cancel_btn.pressed.connect(_on_cancel)


func bind_manager(ph_mgr: PharmacyManager) -> void:
	_ph_mgr = ph_mgr
	refresh()


func refresh() -> void:
	if _ph_mgr == null or order_list == null:
		return
	order_list.clear()
	_order_ids.clear()
	for o in _ph_mgr.so_mgr.get_all_orders():
		_order_ids.append(o.service_order_id)
		var ph := o.assigned_pharmacist_id if not o.assigned_pharmacist_id.is_empty() else "Unassigned"
		order_list.add_item("%s | %s (%s) | Items: %d | Pharmacist: %s | [%s]" % [
			o.service_order_id, o.patient_name, o.visit_id, o.items.size(), ph, o.get_status_label()
		])


func _get_selected_id() -> String:
	var sel := order_list.get_selected_items()
	if sel.is_empty():
		return ""
	return _order_ids[sel[0]]


func _on_assign() -> void:
	var oid := _get_selected_id()
	if oid.is_empty() or _ph_mgr == null:
		return
	var res := _ph_mgr.so_mgr.assign_pharmacist(oid)
	status_lbl.text = "Assigned pharmacist to %s." % oid if res["ok"] else str(res["error"])
	refresh()


func _on_prepare() -> void:
	var oid := _get_selected_id()
	if oid.is_empty() or _ph_mgr == null:
		return
	var res := _ph_mgr.so_mgr.prepare_order(oid, false, "PLAYER")
	status_lbl.text = "Order %s prepared & stock reserved — Ready for Pickup!" % oid if res["ok"] else str(res["error"])
	refresh()


func _on_handover() -> void:
	var oid := _get_selected_id()
	if oid.is_empty() or _ph_mgr == null:
		return
	var res := _ph_mgr.so_mgr.complete_handover(oid, "PLAYER")
	status_lbl.text = "Handover complete! Deducted %d units (₱%d)." % [int(res["units_fulfilled"]), int(res["value_php"])] if res["ok"] else str(res["error"])
	refresh()


func _on_cancel() -> void:
	var oid := _get_selected_id()
	if oid.is_empty() or _ph_mgr == null:
		return
	var res := _ph_mgr.so_mgr.cancel_order(oid, "PLAYER")
	status_lbl.text = "Cancelled %s (released %d reserved units)." % [oid, int(res["released_units"])] if res["ok"] else str(res["error"])
	refresh()
