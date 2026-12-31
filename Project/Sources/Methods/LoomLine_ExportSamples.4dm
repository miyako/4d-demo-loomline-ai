var $outDir : 4D.Folder
var $docSvc : cs.DocumentService
var $ord1 : cs.ProductionOrdersEntity
var $quote : cs.QuotationsEntity
$docSvc:=cs.DocumentService.new()
$outDir:=Folder(fk database folder).folder("docs").folder("samples")
$ord1:=ds.ProductionOrders.query("orderNumber = :1"; "WO-2026-0104").first()
$quote:=ds.Quotations.query("quoteNumber = :1"; "QT-2026-0042").first()
If ($ord1#Null)
	$docSvc.issueJobTraveller($ord1; $outDir; "planner")
	$docSvc.issueQualityRecord($ord1; $outDir; "quality_inspector")
End if 
If ($quote#Null)
	$docSvc.issueQuotationDoc($quote; $outDir; "sales")
End if 
ALERT("Exported sample documents to "+$outDir.path)
