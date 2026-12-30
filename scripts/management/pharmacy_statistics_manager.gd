class_name PharmacyStatisticsManager
extends Node
## Derives authoritative fictional pharmacy gameplay statistics from inventory, purchasing, and service orders.

var _inv_mgr: InventoryManager = null
var _po_mgr: PurchaseOrderManager = null
var _del_mgr: DeliveryManager = null
var _recv_mgr: GoodsReceivingManager = null
var _so_mgr: PharmacyServiceOrderManager = null


func bind_managers(
	inv_mgr: InventoryManager,
	po_mgr: PurchaseOrderManager,
	del_mgr: DeliveryManager,
	recv_mgr: GoodsReceivingManager,
	so_mgr: PharmacyServiceOrderManager
) -> void:
	_inv_mgr = inv_mgr
	_po_mgr = po_mgr
	_del_mgr = del_mgr
	_recv_mgr = recv_mgr
	_so_mgr = so_mgr


func get_summary() -> Dictionary:
	if _inv_mgr == null:
		return {}
	var completed_so := 0
	var cancelled_so := 0
	var unfulfilled_so := 0
	var prep_mins_total := 0
	if _so_mgr != null:
		for o in _so_mgr.get_all_orders():
			match o.status:
				PharmacyServiceOrderData.OrderStatus.COMPLETED:
					completed_so += 1
					var dur := (o.completed_day - o.created_day) * 1440 + (o.completed_minute - o.created_minute)
					prep_mins_total += maxi(1, dur)
				PharmacyServiceOrderData.OrderStatus.CANCELLED:
					cancelled_so += 1
				_:
					unfulfilled_so += 1

	var purchased_php := 0
	if _po_mgr != null:
		for po in _po_mgr.get_all_orders():
			if po.status != PurchaseOrderData.POStatus.CANCELLED and po.status != PurchaseOrderData.POStatus.DRAFT:
				purchased_php += po.total_cost_php

	var expired_units := 0
	var damaged_units := 0
	for tx in _inv_mgr.tx_mgr.get_all_transactions():
		if tx.transaction_type == InventoryTransactionData.TransactionType.STOCK_EXPIRED:
			expired_units += absi(tx.quantity_change)
		elif tx.transaction_type == InventoryTransactionData.TransactionType.STOCK_DAMAGED:
			damaged_units += absi(tx.quantity_change)

	return {
		"total_skus": _inv_mgr.get_all_items().size(),
		"total_available_units": _inv_mgr.get_total_available_units(),
		"total_reserved_units": _inv_mgr.get_total_reserved_units(),
		"total_inventory_value_php": _inv_mgr.get_total_inventory_value_php(),
		"total_purchased_php": purchased_php,
		"total_units_received": _recv_mgr.total_units_received if _recv_mgr != null else 0,
		"low_stock_count": _inv_mgr.get_low_stock_items().size(),
		"out_of_stock_count": _inv_mgr.get_out_of_stock_items().size(),
		"expired_batch_count": _inv_mgr.batch_mgr.get_expired_batch_count(),
		"expired_units": expired_units,
		"damaged_units": damaged_units,
		"pending_purchase_orders": _po_mgr.get_pending_order_count() if _po_mgr != null else 0,
		"pending_deliveries": _del_mgr.get_pending_delivery_count() if _del_mgr != null else 0,
		"completed_service_orders": completed_so,
		"cancelled_service_orders": cancelled_so,
		"unfulfilled_service_orders": unfulfilled_so,
		"avg_prep_minutes": int(round(float(prep_mins_total) / maxf(1.0, float(completed_so)))) if completed_so > 0 else 0,
		"total_transactions": _inv_mgr.tx_mgr.get_count(),
	}


func serialize() -> Dictionary:
	return {"schema_version": 1, "snapshot": get_summary()}
