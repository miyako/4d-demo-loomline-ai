Class extends Entity

Function get remainingDispatchQty() : Real
	var $rem : Real
	$rem:=Num(This.acceptedQty)-Num(This.dispatchedQty)
	If ($rem<0)
		$rem:=0
	End if 
	return Round($rem; 3)

Function get hasApprovedConcession() : Boolean
	If (This.concessions#Null)
		return (This.concessions.query("concessionState = :1"; "approved").length>0)
	End if 
	return False

Function get isOnTime() : Boolean
	If (This.dispatchedOn=!00-00-00!) | (This.dueOn=!00-00-00!)
		return False
	End if 
	return (This.dispatchedOn<=This.dueOn)
