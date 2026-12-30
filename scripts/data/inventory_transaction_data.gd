class_name InventoryTransactionData
extends Resource
## Immutable audit record for every inventory quantity change (TXN-000001+).

enum TransactionType {
	STOCK_INITIALIZED,
	PURCHASE_ORDER_CREATED,
	DELIVERY_RECEIVED,
	STOCK_ADJUSTED,
	STOCK_RESERVED,
	STOCK_RELEASED,
	ORDER_FULFILLED,
	STOCK_DAMAGED,
	STOCK_EXPIRED,
	STOCK_RETURNED,
	STOCK_CORRECTED,
}

@export var transaction_id: String = ""
@export var item_id: String = ""
@export var batch_id: String = ""
@export var transaction_type: TransactionType = TransactionType.STOCK_ADJUSTED
@export var quantity_change: int = 0
@export var previous_balance: int = 0
@export var new_balance: int = 0
@export var game_day: int = 1
@export var game_minute: int = 480
@export var reference_id: String = ""
@export var responsible_actor: String = "SYSTEM"
@export var reason: String = ""


func get_type_label() -> String:
	return TransactionType.keys()[clampi(int(transaction_type), 0, TransactionType.size() - 1)]


func to_dict() -> Dictionary:
	return {
		"transaction_id": transaction_id,
		"item_id": item_id,
		"batch_id": batch_id,
		"transaction_type": int(transaction_type),
		"quantity_change": quantity_change,
		"previous_balance": previous_balance,
		"new_balance": new_balance,
		"game_day": game_day,
		"game_minute": game_minute,
		"reference_id": reference_id,
		"responsible_actor": responsible_actor,
		"reason": reason,
	}


static func from_dict(d: Dictionary) -> InventoryTransactionData:
	var tx := InventoryTransactionData.new()
	tx.transaction_id = str(d.get("transaction_id", ""))
	tx.item_id = str(d.get("item_id", ""))
	tx.batch_id = str(d.get("batch_id", ""))
	tx.transaction_type = clampi(int(d.get("transaction_type", 3)), 0, TransactionType.size() - 1) as TransactionType
	tx.quantity_change = int(d.get("quantity_change", 0))
	tx.previous_balance = int(d.get("previous_balance", 0))
	tx.new_balance = int(d.get("new_balance", 0))
	tx.game_day = maxi(1, int(d.get("game_day", 1)))
	tx.game_minute = clampi(int(d.get("game_minute", 480)), 0, 1439)
	tx.reference_id = str(d.get("reference_id", ""))
	tx.responsible_actor = str(d.get("responsible_actor", "SYSTEM"))
	tx.reason = str(d.get("reason", ""))
	return tx
