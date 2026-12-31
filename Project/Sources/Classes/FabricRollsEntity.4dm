Class extends Entity

Function get onHandM() : Real
	var $sum : Real
	$sum:=0
	If (This.movements#Null)
		$sum:=This.movements.sum("lengthDeltaM")
	End if 
	return Round($sum; 3)

Function get reservedM() : Real
	var $sum : Real
	$sum:=0
	If (This.reservations#Null)
		$sum:=This.reservations.query("resState = :1"; "active").sum("reservedLengthM")
	End if 
	return Round($sum; 3)

Function get availableM() : Real
	return Round(This.onHandM-This.reservedM; 3)

Function get lotCode() : Text
	If (This.dyeLot#Null)
		return String(This.dyeLot.lotCode)
	End if 
	return ""

Function get shadeLabel() : Text
	If (This.dyeLot#Null)
		return String(This.dyeLot.shadeName)+" ("+String(This.dyeLot.lotCode)+")"
	End if 
	return String(This.shadeCode)
