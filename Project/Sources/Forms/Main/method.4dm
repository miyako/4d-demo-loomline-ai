If (FORM Event.code=On Load)
	var $svc : cs.SearchService
	$svc:=cs.SearchService.new()
	Form.kpis:=$svc.dashboardKpis()
	Form.orders:=$svc.searchOrders(""; "all")
	Form.selectedOrder:=(Form.orders.length>0) ? Form.orders.first() : Null
End if 
