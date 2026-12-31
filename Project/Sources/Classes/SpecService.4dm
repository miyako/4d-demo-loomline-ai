Class constructor()

Function computeMaterialCost($specRev : cs.SpecRevisionsEntity) : Real
	var $item : cs.BomItemsEntity
	var $total : Real
	$total:=0
	If ($specRev#Null)
		For each ($item; $specRev.bomItems)
			$total:=$total+(Num($item.qtyPerUnit)*Num($item.unitCostGBP))
		End for each 
	End if 
	return Round($total; 2)

Function buildSnapshot($specRev : cs.SpecRevisionsEntity) : Object
	var $bomList : Collection
	var $opList : Collection
	var $item : cs.BomItemsEntity
	var $op : cs.RouteOpsEntity
	$bomList:=[]
	$opList:=[]
	For each ($item; $specRev.bomItems)
		$bomList.push({itemCode: String($item.itemCode); itemLabel: String($item.itemLabel); materialKind: String($item.materialKind); qtyPerUnit: Num($item.qtyPerUnit); unitName: String($item.unitName); unitCostGBP: Num($item.unitCostGBP); wastagePct: Num($item.wastagePct)})
	End for each 
	For each ($op; $specRev.routeOps.orderBy("seqNo asc"))
		$opList.push({seqNo: Num($op.seqNo); stageName: String($op.stageName); opName: String($op.opName); stdMinutes: Num($op.stdMinutes); isMandatory: Bool($op.isMandatory); checkRequired: Bool($op.checkRequired)})
	End for each 
	return {\
		revCode: String($specRev.revCode); \
		revNumber: Num($specRev.revNumber); \
		productSku: ($specRev.product#Null) ? String($specRev.product.sku) : ""; \
		productTitle: ($specRev.product#Null) ? String($specRev.product.title) : ""; \
		widthCm: Num($specRev.widthCm); \
		dropCm: Num($specRev.dropCm); \
		patternRepeatCm: Num($specRev.patternRepeatCm); \
		toleranceMm: Num($specRev.toleranceMm); \
		labourHours: Num($specRev.labourHours); \
		unitPriceGBP: Num($specRev.unitPriceGBP); \
		bomItems: $bomList; \
		routeOps: $opList; \
		frozenAt: Timestamp\
	}

Function createNewRevision($product : cs.ProductsEntity; $updates : Object; $actorName : Text) : Object
	var $newRev : cs.SpecRevisionsEntity
	var $prevRev : cs.SpecRevisionsEntity
	var $nextNum : Integer
	var $st : Object
	var $bom : cs.BomItemsEntity
	var $newBom : cs.BomItemsEntity
	var $op : cs.RouteOpsEntity
	var $newOp : cs.RouteOpsEntity
	var $audit : cs.AuditService
	$audit:=cs.AuditService.new()

	START TRANSACTION
	$nextNum:=Num($product.latestRevNum)+1
	$prevRev:=ds.SpecRevisions.query("productID = :1"; $product.ID).orderBy("revNumber desc").first()
	$newRev:=ds.SpecRevisions.new()
	$newRev.productID:=$product.ID
	$newRev.revNumber:=$nextNum
	$newRev.revCode:=String($product.sku)+"-R"+String($nextNum)
	$newRev.widthCm:=($updates.widthCm#Null) ? Num($updates.widthCm) : (($prevRev#Null) ? Num($prevRev.widthCm) : Num($product.defaultWidthCm))
	$newRev.dropCm:=($updates.dropCm#Null) ? Num($updates.dropCm) : (($prevRev#Null) ? Num($prevRev.dropCm) : 0)
	$newRev.patternRepeatCm:=($updates.patternRepeatCm#Null) ? Num($updates.patternRepeatCm) : (($prevRev#Null) ? Num($prevRev.patternRepeatCm) : 0)
	$newRev.toleranceMm:=($updates.toleranceMm#Null) ? Num($updates.toleranceMm) : (($prevRev#Null) ? Num($prevRev.toleranceMm) : 5)
	$newRev.labourHours:=($updates.labourHours#Null) ? Num($updates.labourHours) : (($prevRev#Null) ? Num($prevRev.labourHours) : 1)
	$newRev.unitPriceGBP:=($updates.unitPriceGBP#Null) ? Num($updates.unitPriceGBP) : (($prevRev#Null) ? Num($prevRev.unitPriceGBP) : 0)
	$newRev.isFrozen:=False
	$newRev.createdOn:=Current date
	$newRev.notes:=($updates.notes#Null) ? String($updates.notes) : ""
	$st:=$newRev.save()
	If (Not($st.success))
		CANCEL TRANSACTION
		return {success: False; error: "spec_save_failed"; message: String($st.statusText)}
	End if 

	If ($prevRev#Null)
		For each ($bom; $prevRev.bomItems)
			$newBom:=ds.BomItems.new()
			$newBom.specRevisionID:=$newRev.ID
			$newBom.itemCode:=$bom.itemCode
			$newBom.itemLabel:=$bom.itemLabel
			$newBom.materialKind:=$bom.materialKind
			$newBom.qtyPerUnit:=$bom.qtyPerUnit
			$newBom.unitName:=$bom.unitName
			$newBom.unitCostGBP:=$bom.unitCostGBP
			$newBom.wastagePct:=$bom.wastagePct
			$newBom.save()
		End for each 
		For each ($op; $prevRev.routeOps)
			$newOp:=ds.RouteOps.new()
			$newOp.specRevisionID:=$newRev.ID
			$newOp.seqNo:=$op.seqNo
			$newOp.stageName:=$op.stageName
			$newOp.opName:=$op.opName
			$newOp.stdMinutes:=$op.stdMinutes
			$newOp.isMandatory:=$op.isMandatory
			$newOp.checkRequired:=$op.checkRequired
			$newOp.save()
		End for each 
	End if 

	$product.latestRevNum:=$nextNum
	$st:=$product.save()
	If (Not($st.success))
		CANCEL TRANSACTION
		return {success: False; error: "product_update_failed"; message: String($st.statusText)}
	End if 
	$audit.record("SpecRevisions"; $newRev.ID; "create_revision"; $actorName; "Created "+$newRev.revCode)
	VALIDATE TRANSACTION
	return {success: True; revision: $newRev}
