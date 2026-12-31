Class constructor()

Function stageOrder() : Collection
	return ["released"; "cutting"; "sewing"; "finishing"; "inspection"; "packing"; "dispatched"]

Function calculateYield($requiredNetM : Real; $plannedGrossM : Real; $trimAllowanceM : Real) : Object
	var $yieldPct : Real
	var $offcutM : Real
	var $wastePct : Real
	If ($plannedGrossM<=0)
		return {expectedYieldPct: 0; expectedOffcutM: 0; expectedWastePct: 0}
	End if 
	$yieldPct:=Round(($requiredNetM/$plannedGrossM)*100; 2)
	$offcutM:=Round($plannedGrossM-$requiredNetM-$trimAllowanceM; 3)
	If ($offcutM<0)
		$offcutM:=0
	End if 
	$wastePct:=Round((($plannedGrossM-$requiredNetM)/$plannedGrossM)*100; 2)
	return {expectedYieldPct: $yieldPct; expectedOffcutM: $offcutM; expectedWastePct: $wastePct}

Function approveConcession($concession : cs.ConcessionsEntity; $approvedBy : Text; $rationale : Text) : Object
	var $st : Object
	var $audit : cs.AuditService
	$audit:=cs.AuditService.new()
	If ($concession=Null)
		return {success: False; error: "concession_missing"; message: "Concession not found"}
	End if 
	If ($approvedBy="") | ($rationale="")
		return {success: False; error: "approval_incomplete"; message: "Approver name and rationale are required"}
	End if 
	$concession.concessionState:="approved"
	$concession.approvedBy:=$approvedBy
	$concession.approvedOn:=Current date
	$concession.rationaleText:=$rationale
	$st:=$concession.save()
	If (Not($st.success))
		return {success: False; error: "concession_save_failed"; message: String($st.statusText)}
	End if 
	$audit.record("Concessions"; $concession.ID; "approve"; $approvedBy; String($concession.concessionCode)+": "+$rationale)
	return {success: True; concession: $concession}

Function releaseCuttingPlan($plan : cs.CuttingPlansEntity; $allocations : Collection; $actorName : Text) : Object
	var $order : cs.ProductionOrdersEntity
	var $invSvc : cs.InventoryService
	var $audit : cs.AuditService
	var $compat : Object
	var $totalPlannedM : Real
	var $alloc : Object
	var $roll : cs.FabricRollsEntity
	var $calc : Object
	var $line : cs.CuttingLinesEntity
	var $concession : cs.ConcessionsEntity
	var $st : Object

	$invSvc:=cs.InventoryService.new()
	$audit:=cs.AuditService.new()
	$order:=$plan.order

	If ($plan=Null) || ($order=Null)
		return {success: False; error: "plan_missing"; message: "Cutting plan or order missing"}
	End if 

	$totalPlannedM:=0
	For each ($alloc; $allocations)
		$totalPlannedM:=$totalPlannedM+Num($alloc.lengthM)
	End for each 
	If ($totalPlannedM<Num($plan.requiredNetM))
		return {success: False; error: "short_cutting_plan"; message: "Allocated "+String($totalPlannedM)+"m is below required "+String($plan.requiredNetM)+"m"}
	End if 

	$compat:=$invSvc.checkShadeCompatibility($order; $allocations)
	If (Not($compat.compatible))
		return {success: False; error: $compat.error; message: $compat.message; lots: $compat.lots}
	End if 

	START TRANSACTION
	$st:=$invSvc.reserveRolls($order; $allocations; $actorName)
	If (Not($st.success))
		CANCEL TRANSACTION
		return $st
	End if 

	For each ($alloc; $allocations)
		$roll:=ds.FabricRolls.get(Num($alloc.rollID))
		$line:=ds.CuttingLines.new()
		$line.cuttingPlanID:=$plan.ID
		$line.fabricRollID:=$roll.ID
		$line.plannedCutM:=Round(Num($alloc.lengthM); 3)
		$line.actualCutM:=0
		$line.remnantM:=0
		$line.wasteM:=0
		$line.dyeLotCode:=$roll.lotCode
		$line.save()
	End for each 

	$calc:=This.calculateYield(Num($plan.requiredNetM); $totalPlannedM; Num($plan.trimAllowanceM))
	$plan.plannedGrossM:=Round($totalPlannedM; 3)
	$plan.expectedYieldPct:=$calc.expectedYieldPct
	$plan.expectedOffcutM:=$calc.expectedOffcutM
	$plan.expectedWastePct:=$calc.expectedWastePct
	$plan.hasLotMix:=Bool($compat.hasLotMix)
	If (Bool($compat.hasLotMix)) && (Bool($compat.concessionApproved))
		$concession:=ds.Concessions.query("orderID = :1 and concessionState = :2"; $order.ID; "approved").first()
		If ($concession#Null)
			$plan.concessionID:=$concession.ID
		End if 
	End if 
	$plan.planState:="released"
	$plan.releasedOn:=Current date
	$st:=$plan.save()
	If (Not($st.success))
		CANCEL TRANSACTION
		return {success: False; error: "plan_save_failed"; message: String($st.statusText)}
	End if 
	$audit.record("CuttingPlans"; $plan.ID; "release"; $actorName; String($plan.planCode)+" released ("+String($plan.expectedYieldPct)+"% yield)")
	VALIDATE TRANSACTION
	return {success: True; plan: $plan; yield: $calc; lotMixApproved: Bool($compat.hasLotMix)}

Function advanceStage($order : cs.ProductionOrdersEntity; $targetStage : Text; $actorName : Text) : Object
	var $stages : Collection
	var $curIdx : Integer
	var $tgtIdx : Integer
	var $incomplete : cs.OrderOperationsSelection
	var $openDefects : cs.QualityEventsSelection
	var $st : Object
	var $audit : cs.AuditService
	$audit:=cs.AuditService.new()
	$stages:=This.stageOrder()
	$curIdx:=$stages.indexOf(String($order.orderStage))
	$tgtIdx:=$stages.indexOf($targetStage)
	If ($tgtIdx=-1)
		return {success: False; error: "unknown_stage"; message: "Unknown stage: "+$targetStage}
	End if 
	If ($tgtIdx#($curIdx+1))
		return {success: False; error: "invalid_transition"; message: "Cannot jump from "+String($order.orderStage)+" to "+$targetStage}
	End if 

	$incomplete:=ds.OrderOperations.query("orderID = :1 and stageName = :2 and isMandatory = :3 and opState # :4"; $order.ID; String($order.orderStage); True; "complete")
	If ($incomplete.length>0)
		return {success: False; error: "mandatory_ops_incomplete"; message: String($incomplete.length)+" mandatory operation(s) incomplete in stage "+String($order.orderStage)}
	End if 

	If ($targetStage="packing") | ($targetStage="dispatched")
		$openDefects:=ds.QualityEvents.query("orderID = :1 and resolvedFlag = :2 and severity = :3"; $order.ID; False; "critical")
		If ($openDefects.length>0)
			return {success: False; error: "blocking_quality_event"; message: String($openDefects.length)+" critical unresolved quality event(s) block "+$targetStage}
		End if 
	End if 

	$order.orderStage:=$targetStage
	If ($targetStage="dispatched")
		$order.dispatchedOn:=Current date
	End if 
	$st:=$order.save()
	If (Not($st.success))
		return {success: False; error: "order_stage_failed"; message: String($st.statusText)}
	End if 
	$audit.record("ProductionOrders"; $order.ID; "stage_"+$targetStage; $actorName; String($order.orderNumber)+" -> "+$targetStage)
	return {success: True; order: $order}

Function recordQualityEvent($order : cs.ProductionOrdersEntity; $opID : Integer; $kind : Text; $severity : Text; $defectQty : Real; $reworkQty : Real; $scrapQty : Real; $reasonCode : Text; $detail : Text; $inspector : Text) : Object
	var $ev : cs.QualityEventsEntity
	var $st : Object
	var $audit : cs.AuditService
	$audit:=cs.AuditService.new()
	If ($reworkQty<0) | ($scrapQty<0) | ($defectQty<0)
		return {success: False; error: "negative_qty"; message: "Defect, rework and scrap quantities must be non-negative"}
	End if 
	If ($reworkQty>0) && ($scrapQty>0) && ($reasonCode="")
		return {success: False; error: "reason_required"; message: "Reason code is required when logging rework or scrap"}
	End if 

	START TRANSACTION
	$order.reload()
	$ev:=ds.QualityEvents.new()
	$ev.orderID:=$order.ID
	If ($opID>0)
		$ev.orderOpID:=$opID
	End if 
	$ev.eventKind:=$kind
	$ev.severity:=$severity
	$ev.defectQty:=$defectQty
	$ev.reworkQty:=$reworkQty
	$ev.scrapQty:=$scrapQty
	$ev.reasonCode:=$reasonCode
	$ev.detailText:=$detail
	$ev.inspectorName:=$inspector
	$ev.recordedOn:=Current date
	$ev.resolvedFlag:=($kind="inspection_pass")
	$st:=$ev.save()
	If (Not($st.success))
		CANCEL TRANSACTION
		return {success: False; error: "quality_save_failed"; message: String($st.statusText)}
	End if 

	$order.reworkQty:=Num($order.reworkQty)+$reworkQty
	$order.scrapQty:=Num($order.scrapQty)+$scrapQty
	$order.acceptedQty:=Num($order.completedQty)-Num($order.scrapQty)
	If (Num($order.acceptedQty)<0)
		$order.acceptedQty:=0
	End if 
	$st:=$order.save()
	If (Not($st.success))
		CANCEL TRANSACTION
		return {success: False; error: "order_qty_failed"; message: String($st.statusText)}
	End if 
	$audit.record("QualityEvents"; $ev.ID; $kind; $inspector; String($order.orderNumber)+" rework="+String($reworkQty)+" scrap="+String($scrapQty)+" ("+$reasonCode+")")
	VALIDATE TRANSACTION
	return {success: True; event: $ev; acceptedQty: Num($order.acceptedQty)}

Function createDispatch($order : cs.ProductionOrdersEntity; $qtyShipped : Real; $carrier : Text; $tracking : Text; $recipient : Text; $actorName : Text) : Object
	var $newTotal : Real
	var $note : cs.DispatchNotesEntity
	var $st : Object
	var $audit : cs.AuditService
	var $count : Integer
	$audit:=cs.AuditService.new()

	If ($qtyShipped<=0)
		return {success: False; error: "invalid_dispatch_qty"; message: "Dispatch quantity must be positive"}
	End if 
	$newTotal:=Num($order.dispatchedQty)+$qtyShipped
	If ($newTotal>Num($order.acceptedQty))
		return {success: False; error: "dispatch_exceeds_accepted"; message: "Cannot dispatch "+String($newTotal)+" total; accepted finished qty is "+String($order.acceptedQty)}
	End if 

	START TRANSACTION
	$order.reload()
	$count:=ds.DispatchNotes.all().length+1
	$note:=ds.DispatchNotes.new()
	$note.dispatchNumber:="DN-"+String(Year of(Current date))+"-"+String($count; "0000")
	$note.orderID:=$order.ID
	$note.dispatchState:="issued"
	$note.qtyShipped:=$qtyShipped
	$note.carrierName:=$carrier
	$note.trackingRef:=$tracking
	$note.shippedOn:=Current date
	$note.recipientText:=$recipient
	$note.idempotencyKey:=Generate UUID
	$st:=$note.save()
	If (Not($st.success))
		CANCEL TRANSACTION
		return {success: False; error: "dispatch_save_failed"; message: String($st.statusText)}
	End if 

	$order.dispatchedQty:=$newTotal
	If ($newTotal>=Num($order.acceptedQty)) && (Num($order.acceptedQty)>0)
		$order.orderStage:="dispatched"
		$order.dispatchedOn:=Current date
	End if 
	$st:=$order.save()
	If (Not($st.success))
		CANCEL TRANSACTION
		return {success: False; error: "order_dispatch_failed"; message: String($st.statusText)}
	End if 
	$audit.record("DispatchNotes"; $note.ID; "issue_dispatch"; $actorName; String($note.dispatchNumber)+" qty="+String($qtyShipped))
	VALIDATE TRANSACTION
	return {success: True; dispatchNote: $note}
