If (FORM Event.code=On Clicked)
	var $svc : cs.SearchService
	$svc:=cs.SearchService.new()
	Form.kpis:=$svc.dashboardKpis()
	Form.orders:=$svc.searchOrders(""; "all")
End if 
