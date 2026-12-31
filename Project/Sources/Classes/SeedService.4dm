Class constructor()

Function seedIfEmpty() : Object
	If (ds.Products.all().length>0)
		return {seeded: False; reason: "already_populated"}
	End if 
	return This._populate()

Function _mkCustomer($code : Text; $name : Text; $contact : Text; $email : Text; $cc : Text; $cur : Text; $addr : Text) : cs.CustomersEntity
	var $c : cs.CustomersEntity
	$c:=ds.Customers.new()
	$c.customerCode:=$code
	$c.companyName:=$name
	$c.contactName:=$contact
	$c.email:=$email
	$c.countryCode:=$cc
	$c.currencyCode:=$cur
	$c.addressText:=$addr
	$c.save()
	return $c

Function _mkProduct($sku : Text; $title : Text; $cat : Text; $family : Text; $w : Real; $rate : Real; $revNum : Integer) : cs.ProductsEntity
	var $p : cs.ProductsEntity
	$p:=ds.Products.new()
	$p.sku:=$sku
	$p.title:=$title
	$p.category:=$cat
	$p.fabricFamily:=$family
	$p.defaultWidthCm:=$w
	$p.defaultCurrency:="GBP"
	$p.labourRatePerHr:=$rate
	$p.isActive:=True
	$p.latestRevNum:=$revNum
	$p.save()
	return $p

Function _mkRev($p : cs.ProductsEntity; $num : Integer; $w : Real; $drop : Real; $repeat : Real; $tol : Real; $hrs : Real; $price : Real; $frozen : Boolean; $notes : Text) : cs.SpecRevisionsEntity
	var $r : cs.SpecRevisionsEntity
	$r:=ds.SpecRevisions.new()
	$r.productID:=$p.ID
	$r.revNumber:=$num
	$r.revCode:=String($p.sku)+"-R"+String($num)
	$r.widthCm:=$w
	$r.dropCm:=$drop
	$r.patternRepeatCm:=$repeat
	$r.toleranceMm:=$tol
	$r.labourHours:=$hrs
	$r.unitPriceGBP:=$price
	$r.isFrozen:=$frozen
	$r.createdOn:=Add to date(Current date; 0; 0; -20+$num)
	$r.notes:=$notes
	$r.save()
	return $r

Function _mkBom($rev : cs.SpecRevisionsEntity; $code : Text; $label : Text; $kind : Text; $qty : Real; $unit : Text; $cost : Real; $waste : Real)
	var $b : cs.BomItemsEntity
	$b:=ds.BomItems.new()
	$b.specRevisionID:=$rev.ID
	$b.itemCode:=$code
	$b.itemLabel:=$label
	$b.materialKind:=$kind
	$b.qtyPerUnit:=$qty
	$b.unitName:=$unit
	$b.unitCostGBP:=$cost
	$b.wastagePct:=$waste
	$b.save()

Function _mkRoute($rev : cs.SpecRevisionsEntity; $seq : Integer; $stage : Text; $op : Text; $mins : Real; $mand : Boolean; $chk : Boolean)
	var $ro : cs.RouteOpsEntity
	$ro:=ds.RouteOps.new()
	$ro.specRevisionID:=$rev.ID
	$ro.seqNo:=$seq
	$ro.stageName:=$stage
	$ro.opName:=$op
	$ro.stdMinutes:=$mins
	$ro.isMandatory:=$mand
	$ro.checkRequired:=$chk
	$ro.save()

Function _mkLot($code : Text; $p : cs.ProductsEntity; $shade : Text; $hex : Text; $sup : Text; $dE : Real; $notes : Text) : cs.DyeLotsEntity
	var $l : cs.DyeLotsEntity
	$l:=ds.DyeLots.new()
	$l.lotCode:=$code
	$l.productID:=$p.ID
	$l.shadeName:=$shade
	$l.shadeHex:=$hex
	$l.supplierName:=$sup
	$l.dyedOn:=Add to date(Current date; 0; 0; -45)
	$l.deltaE:=$dE
	$l.notes:=$notes
	$l.save()
	return $l

Function _mkRoll($code : Text; $p : cs.ProductsEntity; $lot : cs.DyeLotsEntity; $supLot : Text; $shade : Text; $w : Real; $len : Real; $rack : Text; $cost : Real) : cs.FabricRollsEntity
	var $r : cs.FabricRollsEntity
	var $inv : cs.InventoryService
	$inv:=cs.InventoryService.new()
	$r:=ds.FabricRolls.new()
	$r.rollCode:=$code
	$r.productID:=$p.ID
	$r.dyeLotID:=$lot.ID
	$r.supplierLot:=$supLot
	$r.shadeCode:=$shade
	$r.widthCm:=$w
	$r.originalLengthM:=$len
	$r.rackLocation:=$rack
	$r.inspectionState:="passed"
	$r.rollState:="available"
	$r.receivedOn:=Add to date(Current date; 0; 0; -30)
	$r.unitCostPerM:=$cost
	$r.save()
	$inv.recordMovement($r; "receipt"; $len; 0; "stores"; "GRN-"+$code; "Initial roll receipt"; "seed-grn-"+$code)
	return $r

Function _populate() : Object
	var $cHarbour; $cMercer; $cKoma : cs.CustomersEntity
	var $pCurtain; $pChair; $pLinen : cs.ProductsEntity
	var $rCurtain1; $rCurtain2; $rChair1 : cs.SpecRevisionsEntity
	var $lotA; $lotB; $lotTerr; $lotSage : cs.DyeLotsEntity
	var $roll1; $roll2; $roll3; $roll4 : cs.FabricRollsEntity
	var $q1; $q2 : cs.QuotationsEntity
	var $ql1; $ql2 : cs.QuoteLinesEntity
	var $ord1; $ord2 : cs.ProductionOrdersEntity
	var $op : cs.OrderOperationsEntity
	var $ro : cs.RouteOpsEntity
	var $cp1 : cs.CuttingPlansEntity
	var $specSvc : cs.SpecService
	var $prodSvc : cs.ProductionService
	var $calc : Object

	$specSvc:=cs.SpecService.new()
	$prodSvc:=cs.ProductionService.new()

	$cHarbour:=This._mkCustomer("CUST-HH"; "Harbour House Hotel"; "Clara Bennett"; "clara@harbourhouse.example"; "GB"; "GBP"; "14 Quay Street, Falmouth TR11 3HH")
	$cMercer:=This._mkCustomer("CUST-MA"; "Mercer Interiors AB"; "Jonas Lind"; "jonas@mercer.example"; "SE"; "EUR"; "Storgatan 22, Gothenburg")
	$cKoma:=This._mkCustomer("CUST-KB"; "Koma Boutique Stays"; "Aoi Takahashi"; "aoi@koma.example"; "JP"; "JPY"; "Minato-ku, Tokyo")

	$pCurtain:=This._mkProduct("CUR-SLATE-320"; "Linen Slate Interlined Curtains"; "curtains"; "Indigo Slate Linen"; 140; 48; 2)
	$pChair:=This._mkProduct("UPH-TERRA-140"; "Club Chair Wool Upholstery"; "upholstery"; "Terracotta Wool"; 140; 55; 1)
	$pLinen:=This._mkProduct("COL-SAGE-280"; "Short-Run Sage Table Linen"; "collection"; "Sage Linen"; 150; 42; 1)

	$rCurtain1:=This._mkRev($pCurtain; 1; 140; 280; 0; 6; 4.5; 420; True; "Initial triple-pleat spec")
	This._mkBom($rCurtain1; "FAB-IS-140"; "Indigo Slate Linen 140cm"; "fabric"; 4.6; "m"; 38; 8)
	This._mkBom($rCurtain1; "LIN-BR-140"; "Thermal Interlining"; "lining"; 4.4; "m"; 11; 5)
	This._mkRoute($rCurtain1; 1; "released"; "Confirm spec & roll allocation"; 15; True; False)
	This._mkRoute($rCurtain1; 2; "cutting"; "Cut panels & match pattern"; 45; True; True)
	This._mkRoute($rCurtain1; 3; "sewing"; "Join drops & triple pleat heading"; 120; True; False)
	This._mkRoute($rCurtain1; 4; "finishing"; "Weighted hem & steam press"; 45; True; False)
	This._mkRoute($rCurtain1; 5; "inspection"; "Final shade & drop inspection"; 25; True; True)
	This._mkRoute($rCurtain1; 6; "packing"; "Fold & brass seal bundle"; 20; True; False)

	$rCurtain2:=This._mkRev($pCurtain; 2; 140; 320; 0; 5; 5.0; 495; True; "Tall-drop hotel spec with tighter 5mm tolerance")
	This._mkBom($rCurtain2; "FAB-IS-140"; "Indigo Slate Linen 140cm"; "fabric"; 4.625; "m"; 38; 9)
	This._mkBom($rCurtain2; "LIN-BR-140"; "Blackout Thermal Interlining"; "lining"; 4.5; "m"; 14; 5)
	This._mkRoute($rCurtain2; 1; "released"; "Confirm spec & roll allocation"; 15; True; False)
	This._mkRoute($rCurtain2; 2; "cutting"; "Cut panels & verify dye lot"; 50; True; True)
	This._mkRoute($rCurtain2; 3; "sewing"; "Join drops & triple pleat heading"; 135; True; False)
	This._mkRoute($rCurtain2; 4; "finishing"; "Weighted hem & steam press"; 50; True; False)
	This._mkRoute($rCurtain2; 5; "inspection"; "Final shade & drop inspection"; 30; True; True)
	This._mkRoute($rCurtain2; 6; "packing"; "Fold & brass seal bundle"; 20; True; False)

	$rChair1:=This._mkRev($pChair; 1; 140; 0; 12; 4; 6.0; 640; False; "Standard club chair wool re-upholstery")
	This._mkBom($rChair1; "FAB-TW-140"; "Terracotta Wool 140cm"; "fabric"; 3.8; "m"; 54; 10)
	This._mkRoute($rChair1; 1; "released"; "Verify frame & allocate wool"; 20; True; False)
	This._mkRoute($rChair1; 2; "cutting"; "Cut seat/back/arms"; 60; True; True)
	This._mkRoute($rChair1; 3; "sewing"; "Pipe & topstitch seams"; 120; True; False)
	This._mkRoute($rChair1; 4; "finishing"; "Tension & staple trim"; 90; True; False)
	This._mkRoute($rChair1; 5; "inspection"; "Final visual check"; 20; True; True)
	This._mkRoute($rChair1; 6; "packing"; "Dust bag & crate"; 20; True; False)

	$lotA:=This._mkLot("LOT-IS-26A"; $pCurtain; "Indigo Slate"; "#1D2939"; "Millhouse Weavers"; 0.0; "Reference master dye lot")
	$lotB:=This._mkLot("LOT-IS-26B"; $pCurtain; "Indigo Slate (warm)"; "#223042"; "Millhouse Weavers"; 1.8; "Second vat; slight warmth delta-E 1.8 — requires concession if mixed with 26A")
	$lotTerr:=This._mkLot("LOT-TW-26A"; $pChair; "Terracotta"; "#B85C38"; "Cotswold Woollen"; 0.2; "Primary autumn batch")
	$lotSage:=This._mkLot("LOT-SL-26A"; $pLinen; "Sage"; "#6E7F6E"; "Belgian Flax Co"; 0.3; "Standard unbleached sage")

	// Core demonstration rolls: ROLL-IS-001 (14.0m) is SHORT for 18.5m net; ROLL-IS-007 (16.0m) is different dye lot!
	$roll1:=This._mkRoll("ROLL-IS-001"; $pCurtain; $lotA; "MW-26A-01"; "IS-SLATE"; 140; 14.0; "A-01-02"; 38)
	$roll2:=This._mkRoll("ROLL-IS-007"; $pCurtain; $lotB; "MW-26B-07"; "IS-SLATE"; 140; 16.0; "A-01-04"; 38)
	$roll3:=This._mkRoll("ROLL-TW-012"; $pChair; $lotTerr; "CW-26A-12"; "TW-CLAY"; 140; 28.0; "B-02-01"; 54)
	$roll4:=This._mkRoll("ROLL-SL-005"; $pLinen; $lotSage; "BF-26A-05"; "SL-SAGE"; 150; 32.0; "C-01-01"; 29)

	// Accepted quote ready for demo conversion test
	$q1:=ds.Quotations.new()
	$q1.quoteNumber:="QT-2026-0041"
	$q1.customerID:=$cHarbour.ID
	$q1.quoteState:="converted"
	$q1.currencyCode:="GBP"
	$q1.fxRateUsed:=1
	$q1.fxSource:="base-currency"
	$q1.quoteDate:=Add to date(Current date; 0; 0; -14)
	$q1.validUntil:=Add to date(Current date; 0; 0; 16)
	$q1.leadWorkingDays:=18
	$q1.estimatedDelivery:=Add to date(Current date; 0; 0; 12)
	$q1.subtotalGBP:=1980
	$q1.totalForeign:=1980
	$q1.idempotencyKey:="seed-q1"
	$q1.save()

	$ql1:=ds.QuoteLines.new()
	$ql1.quotationID:=$q1.ID
	$ql1.specRevisionID:=$rCurtain2.ID
	$ql1.lineNo:=1
	$ql1.descriptionText:="Linen Slate Interlined Curtains — Suite Pairs (R2)"
	$ql1.qty:=4
	$ql1.unitMaterialGBP:=238.75
	$ql1.unitLabourGBP:=240
	$ql1.unitPriceGBP:=495
	$ql1.lineTotalGBP:=1980
	$ql1.save()

	$q2:=ds.Quotations.new()
	$q2.quoteNumber:="QT-2026-0042"
	$q2.customerID:=$cMercer.ID
	$q2.quoteState:="accepted"
	$q2.currencyCode:="EUR"
	$q2.fxRateUsed:=1.17
	$q2.fxSource:="cached"
	$q2.quoteDate:=Add to date(Current date; 0; 0; -3)
	$q2.validUntil:=Add to date(Current date; 0; 0; 27)
	$q2.leadWorkingDays:=15
	$q2.estimatedDelivery:=Add to date(Current date; 0; 0; 21)
	$q2.subtotalGBP:=1280
	$q2.totalForeign:=1497.6
	$q2.idempotencyKey:="seed-q2"
	$q2.save()

	$ql2:=ds.QuoteLines.new()
	$ql2.quotationID:=$q2.ID
	$ql2.specRevisionID:=$rChair1.ID
	$ql2.lineNo:=1
	$ql2.descriptionText:="Club Chair Wool Upholstery — Terracotta"
	$ql2.qty:=2
	$ql2.unitMaterialGBP:=205.2
	$ql2.unitLabourGBP:=330
	$ql2.unitPriceGBP:=640
	$ql2.lineTotalGBP:=1280
	$ql2.save()

	// Demo Order WO-2026-0104 (short roll + dye-lot concession scenario)
	$ord1:=ds.ProductionOrders.new()
	$ord1.orderNumber:="WO-2026-0104"
	$ord1.quotationID:=$q1.ID
	$ord1.customerID:=$cHarbour.ID
	$ord1.specRevisionID:=$rCurtain2.ID
	$ord1.orderStage:="released"
	$ord1.priority:="high"
	$ord1.orderedQty:=4
	$ord1.completedQty:=0
	$ord1.reworkQty:=0
	$ord1.scrapQty:=0
	$ord1.acceptedQty:=0
	$ord1.dispatchedQty:=0
	$ord1.releasedOn:=Add to date(Current date; 0; 0; -2)
	$ord1.dueOn:=Add to date(Current date; 0; 0; 12)
	$ord1.specSnapshot:=$specSvc.buildSnapshot($rCurtain2)
	$ord1.notes:="Demo scenario: ROLL-IS-001 short (14.0m vs 18.5m net / 20.4m gross). Requires concession to mix LOT-IS-26A & LOT-IS-26B."
	$ord1.idempotencyKey:="seed-wo-0104"
	$ord1.save()

	For each ($ro; $rCurtain2.routeOps.orderBy("seqNo asc"))
		$op:=ds.OrderOperations.new()
		$op.orderID:=$ord1.ID
		$op.seqNo:=$ro.seqNo
		$op.stageName:=$ro.stageName
		$op.opName:=$ro.opName
		$op.isMandatory:=$ro.isMandatory
		$op.checkRequired:=$ro.checkRequired
		$op.opState:="pending"
		$op.save()
	End for each 

	$calc:=$prodSvc.calculateYield(18.5; 20.4; 0.8)
	$cp1:=ds.CuttingPlans.new()
	$cp1.planCode:="CP-0104-V1"
	$cp1.orderID:=$ord1.ID
	$cp1.versionNo:=1
	$cp1.planState:="draft"
	$cp1.requiredNetM:=18.5
	$cp1.plannedGrossM:=20.4
	$cp1.trimAllowanceM:=0.8
	$cp1.expectedYieldPct:=$calc.expectedYieldPct
	$cp1.expectedOffcutM:=$calc.expectedOffcutM
	$cp1.expectedWastePct:=$calc.expectedWastePct
	$cp1.hasLotMix:=True
	$cp1.notes:="Awaiting approved dye-lot concession before release."
	$cp1.save()

	// Historical completed & dispatched order for OTD metrics
	$ord2:=ds.ProductionOrders.new()
	$ord2.orderNumber:="WO-2026-0098"
	$ord2.customerID:=$cKoma.ID
	$ord2.specRevisionID:=$rChair1.ID
	$ord2.orderStage:="dispatched"
	$ord2.priority:="normal"
	$ord2.orderedQty:=6
	$ord2.completedQty:=6
	$ord2.reworkQty:=1
	$ord2.scrapQty:=0
	$ord2.acceptedQty:=6
	$ord2.dispatchedQty:=6
	$ord2.releasedOn:=Add to date(Current date; 0; 0; -25)
	$ord2.dueOn:=Add to date(Current date; 0; 0; -5)
	$ord2.dispatchedOn:=Add to date(Current date; 0; 0; -7)
	$ord2.specSnapshot:=$specSvc.buildSnapshot($rChair1)
	$ord2.notes:="Completed on time (2 days early)."
	$ord2.idempotencyKey:="seed-wo-0098"
	$ord2.save()

	return {seeded: True; orders: 2; rolls: 4; lots: 4; quotes: 2}
