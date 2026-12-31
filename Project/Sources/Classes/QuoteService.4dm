Class constructor()

Function addWorkingDays($startDate : Date; $workingDays : Integer; $holidayDates : Collection) : Date
	var $d : Date
	var $added : Integer
	var $dow : Integer
	var $iso : Text
	$d:=$startDate
	$added:=0
	While ($added<$workingDays)
		$d:=Add to date($d; 0; 0; 1)
		$dow:=Day number($d)
		If ($dow#Saturday) && ($dow#Sunday)
			$iso:=String(Year of($d); "0000")+"-"+String(Month of($d); "00")+"-"+String(Day of($d); "00")
			If ($holidayDates=Null) || ($holidayDates.indexOf($iso)=-1)
				$added:=$added+1
			End if 
		End if 
	End while 
	return $d

Function convertToOrder($quote : cs.QuotationsEntity; $dueDate : Date; $actorName : Text) : Object
	var $existing : cs.ProductionOrdersEntity
	var $firstLine : cs.QuoteLinesEntity
	var $specRev : cs.SpecRevisionsEntity
	var $specSvc : cs.SpecService
	var $audit : cs.AuditService
	var $order : cs.ProductionOrdersEntity
	var $routeOp : cs.RouteOpsEntity
	var $ordOp : cs.OrderOperationsEntity
	var $st : Object
	var $idemKey : Text
	var $orderNum : Text
	var $count : Integer

	$specSvc:=cs.SpecService.new()
	$audit:=cs.AuditService.new()

	If ($quote=Null)
		return {success: False; error: "quote_missing"; message: "Quotation not found"}
	End if 
	If (String($quote.quoteState)#"accepted")
		return {success: False; error: "invalid_quote_state"; message: "Only accepted quotations can be converted (current: "+String($quote.quoteState)+")"}
	End if 

	$idemKey:="convert-quote-"+String($quote.ID)
	$existing:=ds.ProductionOrders.query("idempotencyKey = :1"; $idemKey).first()
	If ($existing#Null)
		return {success: False; error: "duplicate_conversion"; message: "Quotation "+String($quote.quoteNumber)+" was already converted to "+String($existing.orderNumber)}
	End if 

	$firstLine:=$quote.lines.orderBy("lineNo asc").first()
	If ($firstLine=Null) || ($firstLine.specRevision=Null)
		return {success: False; error: "quote_no_lines"; message: "Quotation has no line items or spec revision"}
	End if 
	$specRev:=$firstLine.specRevision

	START TRANSACTION
	$count:=ds.ProductionOrders.all().length+101
	$orderNum:="WO-"+String(Year of(Current date))+"-"+String($count; "0000")
	$order:=ds.ProductionOrders.new()
	$order.orderNumber:=$orderNum
	$order.quotationID:=$quote.ID
	$order.customerID:=$quote.customerID
	$order.specRevisionID:=$specRev.ID
	$order.orderStage:="released"
	$order.priority:="normal"
	$order.orderedQty:=Num($firstLine.qty)
	$order.completedQty:=0
	$order.reworkQty:=0
	$order.scrapQty:=0
	$order.acceptedQty:=0
	$order.dispatchedQty:=0
	$order.releasedOn:=Current date
	$order.dueOn:=($dueDate#!00-00-00!) ? $dueDate : $quote.estimatedDelivery
	$order.specSnapshot:=$specSvc.buildSnapshot($specRev)
	$order.notes:="Converted from "+String($quote.quoteNumber)
	$order.idempotencyKey:=$idemKey
	$st:=$order.save()
	If (Not($st.success))
		CANCEL TRANSACTION
		return {success: False; error: "order_save_failed"; message: String($st.statusText)}
	End if 

	$specRev.isFrozen:=True
	$specRev.save()

	For each ($routeOp; $specRev.routeOps.orderBy("seqNo asc"))
		$ordOp:=ds.OrderOperations.new()
		$ordOp.orderID:=$order.ID
		$ordOp.seqNo:=Num($routeOp.seqNo)
		$ordOp.stageName:=String($routeOp.stageName)
		$ordOp.opName:=String($routeOp.opName)
		$ordOp.isMandatory:=Bool($routeOp.isMandatory)
		$ordOp.checkRequired:=Bool($routeOp.checkRequired)
		$ordOp.opState:="pending"
		$ordOp.qtyCompleted:=0
		$ordOp.qtyRework:=0
		$ordOp.qtyScrap:=0
		$ordOp.save()
	End for each 

	$quote.quoteState:="converted"
	$st:=$quote.save()
	If (Not($st.success))
		CANCEL TRANSACTION
		return {success: False; error: "quote_update_failed"; message: String($st.statusText)}
	End if 
	$audit.record("ProductionOrders"; $order.ID; "convert_from_quote"; $actorName; String($quote.quoteNumber)+" -> "+$orderNum+" (frozen "+String($specRev.revCode)+")")
	VALIDATE TRANSACTION
	return {success: True; order: $order}
