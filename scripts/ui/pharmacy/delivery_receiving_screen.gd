class_name DeliveryReceivingScreenUI
extends VBoxContainer
## Incoming deliveries & goods receiving UI.

@onready var del_list: ItemList = $DelList
@onready var receive_btn: Button = $ReceiveBtn
@onready var status_lbl: Label = $StatusLabel

var _ph_mgr: PharmacyManager = null
var _del_ids: Array[String] = []


func _ready() -> void:
	receive_btn.pressed.connect(_on_receive)


func bind_manager(ph_mgr: PharmacyManager) -> void:
	_ph_mgr = ph_mgr
	refresh()


func refresh() -> void:
	if _ph_mgr == null or del_list == null:
		return
	del_list.clear()
	_del_ids.clear()
	for del in _ph_mgr.del_mgr.get_all_deliveries():
		var did := str(del["delivery_id"])
		var st_name: String = str(DeliveryManager.DeliveryStatus.keys()[clampi(int(del["status"]), 0, 4)])
		_del_ids.append(did)
		del_list.add_item("%s | PO: %s | %s | [%s]" % [did, str(del["purchase_order_id"]), str(del["supplier_name"]), st_name])


func _on_receive() -> void:
	var sel := del_list.get_selected_items()
	if sel.is_empty() or _ph_mgr == null:
		return
	var did := _del_ids[sel[0]]
	var res := _ph_mgr.recv_mgr.receive_delivery(did)
	status_lbl.text = "Received %d units into pharmacy stock!" % int(res["units_received"]) if res["ok"] else str(res["error"])
	refresh()
