Class constructor()

Function searchOrders($term : Text; $stageFilter : Text) : cs.ProductionOrdersSelection
	var $sel : cs.ProductionOrdersSelection
	$sel:=ds.ProductionOrders.all()
	If ($stageFilter#"") && ($stageFilter#"all")
		$sel:=$sel.query("orderStage = :1"; $stageFilter)
	End if 
	If ($term#"")
		$sel:=$sel.query("orderNumber = :1 or customer.companyName = :1 or notes = :1"; "@"+$term+"@")
	End if 
	return $sel.orderBy("dueOn asc")

Function dashboardKpis() : Object
	var $orders : cs.ProductionOrdersSelection
	var $dispatched : cs.ProductionOrdersSelection
	var $onTimeCount : Integer
	var $o : cs.ProductionOrdersEntity
	var $rolls : cs.FabricRollsSelection
	var $totalAvailM : Real
	var $r : cs.FabricRollsEntity
	var $plans : cs.CuttingPlansSelection
	var $avgYield : Real
	var $otdPct : Real

	$orders:=ds.ProductionOrders.all()
	$dispatched:=$orders.query("orderStage = :1"; "dispatched")
	$onTimeCount:=0
	For each ($o; $dispatched)
		If ($o.isOnTime)
			$onTimeCount:=$onTimeCount+1
		End if 
	End for each 
	$otdPct:=($dispatched.length>0) ? Round(($onTimeCount/$dispatched.length)*100; 1) : 100

	$rolls:=ds.FabricRolls.all()
	$totalAvailM:=0
	For each ($r; $rolls)
		$totalAvailM:=$totalAvailM+$r.availableM
	End for each 

	$plans:=ds.CuttingPlans.query("expectedYieldPct > 0")
	$avgYield:=($plans.length>0) ? Round($plans.average("expectedYieldPct"); 1) : 0

	return {\
		activeOrders: $orders.query("orderStage # :1"; "dispatched").length; \
		openConcessions: ds.Concessions.query("concessionState = :1"; "pending").length; \
		openDefects: ds.QualityEvents.query("resolvedFlag = :1"; False).length; \
		availableFabricM: Round($totalAvailM; 1); \
		avgYieldPct: $avgYield; \
		onTimeDeliveryPct: $otdPct\
	}
