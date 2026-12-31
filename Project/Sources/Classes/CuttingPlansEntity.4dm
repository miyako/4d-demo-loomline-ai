Class extends Entity

Function get yieldSummary() : Text
	return String(Round(Num(This.expectedYieldPct); 1))+"% yield / "+String(Round(Num(This.expectedOffcutM); 2))+"m offcut / "+String(Round(Num(This.expectedWastePct); 1))+"% waste"
