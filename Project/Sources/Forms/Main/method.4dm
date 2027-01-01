If (FORM Event.code=On Load)
	var $svc : cs.SearchService
	var $focus : cs.ProductionOrdersEntity
	var $specCode : Text
	var $custName : Text
	$svc:=cs.SearchService.new()
	Form.kpis:=$svc.dashboardKpis()
	Form.orders:=$svc.searchOrders(""; "all")
	$focus:=Form.orders.query("orderNumber = :1"; "WO-2026-0104").first()
	If ($focus=Null) && (Form.orders.length>0)
		$focus:=Form.orders.first()
	End if 
	Form.selectedOrder:=$focus
	If ($focus#Null)
		$custName:=($focus.customer#Null) ? String($focus.customer.companyName) : ""
		$specCode:=($focus.specRevision#Null) ? String($focus.specRevision.revCode) : ""
		Form.inspectorText:=String($focus.orderNumber)+"  •  "+Uppercase(String($focus.orderStage))+"\r\r"+$custName+"\rFrozen Spec: "+$specCode+"\r\rQty Ordered: "+String($focus.orderedQty)+"\rAccepted: "+String($focus.acceptedQty)+"  (Rework "+String($focus.reworkQty)+", Scrap "+String($focus.scrapQty)+")\rDispatched: "+String($focus.dispatchedQty)+"\r\rNotes:\r"+String($focus.notes)
	Else 
		Form.inspectorText:="Select an order to inspect specifications, dye-lot status, and notes."
	End if 
End if 

