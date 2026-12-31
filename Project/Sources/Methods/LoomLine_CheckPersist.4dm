// Verifies restart persistence against an existing LoomLine data file
var $ord1 : cs.ProductionOrdersEntity
var $con : cs.ConcessionsEntity
var $roll1 : cs.FabricRollsEntity

$ord1:=ds.ProductionOrders.query("orderNumber = :1"; "WO-2026-0104").first()
ASSERT($ord1#Null; "WO-2026-0104 persisted after restart")
ASSERT($ord1.orderStage="cutting"; "Order stage 'cutting' persisted")
ASSERT($ord1.dispatchedQty=2; "Dispatched qty 2 persisted")
ASSERT($ord1.reworkQty=1; "Rework qty 1 persisted")
ASSERT($ord1.scrapQty=1; "Scrap qty 1 persisted")
ASSERT($ord1.specSnapshot.revCode="CUR-SLATE-320-R2"; "Frozen snapshot R2 persisted")

$con:=ds.Concessions.query("concessionCode = :1"; "CON-2026-0001").first()
ASSERT($con#Null; "Concession persisted")
ASSERT($con.concessionState="approved"; "Concession approval persisted")

$roll1:=ds.FabricRolls.query("rollCode = :1"; "ROLL-IS-001").first()
ASSERT($roll1#Null; "Roll persisted")
ASSERT($roll1.availableM=2; "Derived roll balance 2.0m persisted")

ASSERT(ds.IssuedDocuments.all().length>=4; "Issued documents persisted")
ASSERT(cs.PreferencesService.new().load().theme="Indigo Mill"; "Preferences persisted outside DB")

LOG EVENT(Into system standard outputs; "PERSIST_PASS\n")
QUIT 4D
