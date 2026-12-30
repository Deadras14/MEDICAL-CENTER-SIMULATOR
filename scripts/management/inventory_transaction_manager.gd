class_name InventoryTransactionManager
extends Node
## Maintains the authoritative append-only ledger of all stock transactions (TXN-000001+).

signal transaction_recorded(tx: InventoryTransactionData)

var _transactions: Array[InventoryTransactionData] = []
var next_tx_number: int = 1


func record(
	item_id: String,
	tx_type: InventoryTransactionData.TransactionType,
	qty_change: int,
	prev_bal: int,
	new_bal: int,
	batch_id: String = "",
	ref_id: String = "",
	actor: String = "SYSTEM",
	reason: String = ""
) -> InventoryTransactionData:
	var tx := InventoryTransactionData.new()
	tx.transaction_id = "TXN-%06d" % next_tx_number
	next_tx_number += 1
	tx.item_id = item_id
	tx.batch_id = batch_id
	tx.transaction_type = tx_type
	tx.quantity_change = qty_change
	tx.previous_balance = prev_bal
	tx.new_balance = new_bal
	tx.game_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	tx.game_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	tx.reference_id = ref_id
	tx.responsible_actor = actor
	tx.reason = reason
	_transactions.append(tx)
	transaction_recorded.emit(tx)
	return tx


func get_all_transactions() -> Array[InventoryTransactionData]:
	return _transactions.duplicate()


func get_count() -> int:
	return _transactions.size()


func filter_transactions(item_id: String = "", tx_type: int = -1, actor: String = "", day_filter: int = 0) -> Array[InventoryTransactionData]:
	var out: Array[InventoryTransactionData] = []
	for tx in _transactions:
		if not item_id.is_empty() and tx.item_id != item_id:
			continue
		if tx_type >= 0 and int(tx.transaction_type) != tx_type:
			continue
		if not actor.is_empty() and tx.responsible_actor != actor:
			continue
		if day_filter > 0 and tx.game_day != day_filter:
			continue
		out.append(tx)
	return out


func clear_all() -> void:
	_transactions.clear()
	next_tx_number = 1


func serialize() -> Dictionary:
	var arr: Array = []
	for tx in _transactions:
		arr.append(tx.to_dict())
	return {"schema_version": 1, "next_tx_number": next_tx_number, "transactions": arr}


func deserialize(d: Dictionary) -> void:
	clear_all()
	next_tx_number = maxi(1, int(d.get("next_tx_number", 1)))
	var arr: Variant = d.get("transactions", [])
	if typeof(arr) == TYPE_ARRAY:
		for raw in arr:
			if typeof(raw) == TYPE_DICTIONARY:
				_transactions.append(InventoryTransactionData.from_dict(raw as Dictionary))
