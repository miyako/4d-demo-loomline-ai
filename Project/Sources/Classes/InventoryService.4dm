Class constructor()

Function recordMovement($roll : cs.FabricRollsEntity; $kind : Text; $deltaM : Real; $orderID : Integer; $actorName : Text; $refCode : Text; $reasonText : Text; $idemKey : Text) : Object
	var $existing : cs.RollMovementsEntity
	var $mov : cs.RollMovementsEntity
	var $st : Object
	var $audit : cs.AuditService
	$audit:=cs.AuditService.new()

	If ($idemKey#"")
		$existing:=ds.RollMovements.query("idempotencyKey = :1"; $idemKey).first()
		If ($existing#Null)
			return {success: False; error: "duplicate_movement"; message: "Movement idempotency key already used: "+$idemKey}
		End if 
	End if 

	$mov:=ds.RollMovements.new()
	$mov.fabricRollID:=$roll.ID
	If ($orderID>0)
		$mov.orderID:=$orderID
	End if 
	$mov.movementKind:=$kind
	$mov.lengthDeltaM:=$deltaM
	$mov.occurredOn:=Current date
	$mov.actorName:=$actorName
	$mov.referenceCode:=$refCode
	$mov.reasonText:=$reasonText
	If ($idemKey#"")
		$mov.idempotencyKey:=$idemKey
	Else 
		$mov.idempotencyKey:=Generate UUID
	End if 
	$st:=$mov.save()
	If (Not($st.success))
		return {success: False; error: "movement_save_failed"; message: String($st.statusText)}
	End if 
	$audit.record("RollMovements"; $mov.ID; $kind; $actorName; String($roll.rollCode)+" delta "+String($deltaM)+"m ("+$refCode+")")
	return {success: True; movement: $mov}

Function checkShadeCompatibility($order : cs.ProductionOrdersEntity; $allocations : Collection) : Object
	var $lots : Collection
	var $alloc : Object
	var $roll : cs.FabricRollsEntity
	var $lotCode : Text
	var $hasMix : Boolean
	var $concession : cs.ConcessionsEntity
	$lots:=[]

	For each ($alloc; $allocations)
		$roll:=ds.FabricRolls.get(Num($alloc.rollID))
		If ($roll#Null)
			$lotCode:=$roll.lotCode
			If ($lots.indexOf($lotCode)=-1)
				$lots.push($lotCode)
			End if 
		End if 
	End for each 

	$hasMix:=($lots.length>1)
	If (Not($hasMix))
		return {compatible: True; hasLotMix: False; lots: $lots; concessionApproved: False; message: "Single dye lot"}
	End if 

	$concession:=Null
	If ($order#Null)
		$concession:=ds.Concessions.query("orderID = :1 and concessionState = :2"; $order.ID; "approved").first()
	End if 
	If ($concession#Null)
		return {compatible: True; hasLotMix: True; lots: $lots; concessionApproved: True; concessionCode: String($concession.concessionCode); message: "Dye-lot mix authorised by "+String($concession.concessionCode)}
	End if 
	return {compatible: False; hasLotMix: True; lots: $lots; concessionApproved: False; error: "shade_lot_mismatch"; message: "Incompatible dye lots combined without approved concession: "+$lots.join(", ")}

Function reserveRolls($order : cs.ProductionOrdersEntity; $allocations : Collection; $actorName : Text) : Object
	var $compat : Object
	var $alloc : Object
	var $roll : cs.FabricRollsEntity
	var $reqM : Real
	var $availM : Real
	var $res : cs.RollReservationsEntity
	var $st : Object
	var $created : Collection
	var $audit : cs.AuditService
	$audit:=cs.AuditService.new()
	$created:=[]

	$compat:=This.checkShadeCompatibility($order; $allocations)
	If (Not($compat.compatible))
		return {success: False; error: $compat.error; message: $compat.message; lots: $compat.lots}
	End if 

	START TRANSACTION
	For each ($alloc; $allocations)
		$roll:=ds.FabricRolls.get(Num($alloc.rollID))
		$reqM:=Round(Num($alloc.lengthM); 3)
		If ($roll=Null) | ($reqM<=0)
			CANCEL TRANSACTION
			return {success: False; error: "invalid_allocation"; message: "Invalid roll or length in allocation"}
		End if 
		$availM:=$roll.availableM
		If ($reqM>$availM)
			CANCEL TRANSACTION
			return {success: False; error: "insufficient_length"; message: "Roll "+String($roll.rollCode)+" has "+String($availM)+"m available, needs "+String($reqM)+"m (shortfall "+String(Round($reqM-$availM; 3))+"m)"}
		End if 
		$res:=ds.RollReservations.new()
		$res.orderID:=$order.ID
		$res.fabricRollID:=$roll.ID
		$res.reservedLengthM:=$reqM
		$res.resState:="active"
		$res.createdOn:=Current date
		$res.actorName:=$actorName
		$res.notes:=($alloc.notes#Null) ? String($alloc.notes) : ""
		$st:=$res.save()
		If (Not($st.success))
			CANCEL TRANSACTION
			return {success: False; error: "reservation_save_failed"; message: String($st.statusText)}
		End if 
		$roll.rollState:="allocated"
		$st:=$roll.save()
		If (Not($st.success))
			CANCEL TRANSACTION
			return {success: False; error: "roll_state_failed"; message: String($st.statusText)}
		End if 
		$created.push($res.ID)
	End for each 
	$audit.record("ProductionOrders"; $order.ID; "reserve_rolls"; $actorName; "Reserved "+String($created.length)+" roll(s)")
	VALIDATE TRANSACTION
	return {success: True; reservationIDs: $created; lotMixApproved: Bool($compat.hasLotMix)}
