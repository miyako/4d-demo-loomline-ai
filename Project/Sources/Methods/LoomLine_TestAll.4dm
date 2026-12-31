//%attributes = {"invisible":false}
// LoomLine automated acceptance test suite (run via tool4d --startup-method=LoomLine_TestAll)
var $seed : cs.SeedService
var $inv : cs.InventoryService
var $spec : cs.SpecService
var $quoteSvc : cs.QuoteService
var $prodSvc : cs.ProductionService
var $docSvc : cs.DocumentService
var $extSvc : cs.ExternalApiService
var $prefSvc : cs.PreferencesService
var $searchSvc : cs.SearchService

var $ord1 : cs.ProductionOrdersEntity
var $roll1; $roll2 : cs.FabricRollsEntity
var $plan : cs.CuttingPlansEntity
var $con : cs.ConcessionsEntity
var $quote : cs.QuotationsEntity
var $prod : cs.ProductsEntity
var $res : Object
var $outDir : 4D.Folder
var $docs : Collection
var $results : Object
var $fx : Object
var $holidays : Object
var $climate : Object
var $origRevCode : Text

$seed:=cs.SeedService.new()
$inv:=cs.InventoryService.new()
$spec:=cs.SpecService.new()
$quoteSvc:=cs.QuoteService.new()
$prodSvc:=cs.ProductionService.new()
$docSvc:=cs.DocumentService.new()
$extSvc:=cs.ExternalApiService.new()
$prefSvc:=cs.PreferencesService.new()
$searchSvc:=cs.SearchService.new()

$results:={tests: []; timestamp: Timestamp}

// 1. Seed deterministic dataset idempotently
$res:=$seed.seedIfEmpty()
ASSERT(ds.Products.all().length>=3; "Products seeded")
ASSERT(ds.FabricRolls.all().length>=4; "Rolls seeded")
$results.tests.push({name: "seed_idempotent"; ok: True})

// 2. Derived roll balance (no manual editable balance)
$roll1:=ds.FabricRolls.query("rollCode = :1"; "ROLL-IS-001").first()
$roll2:=ds.FabricRolls.query("rollCode = :1"; "ROLL-IS-007").first()
ASSERT($roll1#Null; "ROLL-IS-001 exists")
ASSERT($roll2#Null; "ROLL-IS-007 exists")
ASSERT($roll1.availableM=14; "ROLL-IS-001 derived availableM = 14.0m")
ASSERT($roll2.availableM=16; "ROLL-IS-007 derived availableM = 16.0m")
$results.tests.push({name: "derived_roll_balance"; ok: True})

// 3. Duplicate movement idempotency
$res:=$inv.recordMovement($roll1; "receipt"; 5; 0; "tester"; "DUP"; "dup check"; "seed-grn-ROLL-IS-001")
ASSERT(Not($res.success); "Duplicate movement rejected")
ASSERT($res.error="duplicate_movement"; "Duplicate movement error code")
ASSERT($roll1.availableM=14; "Balance unchanged after duplicate rejection")
$results.tests.push({name: "movement_idempotency"; ok: True})

// 4. Short-roll reservation rollback
$ord1:=ds.ProductionOrders.query("orderNumber = :1"; "WO-2026-0104").first()
ASSERT($ord1#Null; "WO-2026-0104 exists")
$res:=$inv.reserveRolls($ord1; [{rollID: $roll1.ID; lengthM: 18.5}]; "planner")
ASSERT(Not($res.success); "Short roll reservation rejected")
ASSERT($res.error="insufficient_length"; "Shortfall error returned")
ASSERT($roll1.availableM=14; "Rollback preserved ROLL-IS-001 balance")
$results.tests.push({name: "reservation_rollback_on_shortfall"; ok: True})

// 5. Required demo scenario: block shade-lot mixing without concession
$plan:=ds.CuttingPlans.query("planCode = :1"; "CP-0104-V1").first()
ASSERT($plan#Null; "CP-0104-V1 exists")
$res:=$prodSvc.releaseCuttingPlan($plan; [{rollID: $roll1.ID; lengthM: 12.0}; {rollID: $roll2.ID; lengthM: 8.4}]; "cutting_lead")
ASSERT(Not($res.success); "Shade-lot mix blocked without concession")
ASSERT($res.error="shade_lot_mismatch"; "shade_lot_mismatch error returned")
ASSERT($plan.planState="draft"; "Cutting plan remained draft")
$results.tests.push({name: "shade_lot_block_without_concession"; ok: True})

// 6. Approve concession and release revised cutting plan
$con:=ds.Concessions.new()
$con.concessionCode:="CON-2026-0001"
$con.orderID:=$ord1.ID
$con.concessionKind:="dye_lot_mix"
$con.dyeLotCodes:="LOT-IS-26A, LOT-IS-26B"
$con.summaryText:="Combine LOT-IS-26A (12.0m) and LOT-IS-26B (8.4m) for rear pleats"
$con.concessionState:="pending"
$con.requestedBy:="cutting_lead"
$con.requestedOn:=Current date
$con.save()

$res:=$prodSvc.approveConcession($con; "quality_inspector"; "Customer approved LOT-IS-26B for rear return pleats")
ASSERT($res.success; "Concession approved")

$res:=$prodSvc.releaseCuttingPlan($plan; [{rollID: $roll1.ID; lengthM: 12.0}; {rollID: $roll2.ID; lengthM: 8.4}]; "cutting_lead")
ASSERT($res.success; "Cutting plan released with approved concession")
ASSERT($plan.planState="released"; "Cutting plan state is released")
ASSERT(Round($plan.expectedYieldPct; 1)=90.7; "Yield calculation = 90.7%")
$roll1.reload()
$roll2.reload()
ASSERT($roll1.availableM=2; "ROLL-IS-001 derived availableM = 2.0m after 12.0m reserve")
ASSERT($roll2.availableM=7.6; "ROLL-IS-007 derived availableM = 7.6m after 8.4m reserve")
LOG EVENT(Into system standard outputs; "T6_OK\n")
$results.tests.push({name: "concession_and_cutting_plan_release"; ok: True; yieldPct: $plan.expectedYieldPct})

// 7. Stage-transition guard blocks skipping incomplete mandatory ops
$res:=$prodSvc.advanceStage($ord1; "sewing"; "planner")
ASSERT(Not($res.success); "Cannot jump released -> sewing")
$res:=$prodSvc.advanceStage($ord1; "cutting"; "planner")
ASSERT(Not($res.success); "Cannot leave released with mandatory op pending")
var $firstOp : cs.OrderOperationsEntity
$firstOp:=ds.OrderOperations.query("orderID = :1 and stageName = :2"; $ord1.ID; "released").first()
$firstOp.opState:="complete"
$firstOp.completedOn:=Current date
$firstOp.save()
$res:=$prodSvc.advanceStage($ord1; "cutting"; "planner")
ASSERT($res.success; "Stage advances released -> cutting once mandatory op complete")
LOG EVENT(Into system standard outputs; "T7_OK\n")
$results.tests.push({name: "stage_transition_guard"; ok: True})

// 8. Rework & scrap recorded separately + dispatch cap enforced
$ord1.completedQty:=4
$ord1.save()
$res:=$prodSvc.recordQualityEvent($ord1; 0; "rework"; "minor"; 1; 1; 0; "PLEAT-ALIGN"; "Minor pleat alignment"; "quality_inspector")
ASSERT($res.success; "Rework event logged")
$ord1.reload()
ASSERT($ord1.acceptedQty=4; "Rework does not permanently reduce completed qty")
$res:=$prodSvc.recordQualityEvent($ord1; 0; "scrap"; "major"; 1; 0; 1; "TEAR-EDGE"; "Edge tear on panel 4"; "quality_inspector")
ASSERT($res.success; "Scrap event logged")
$ord1.reload()
ASSERT($ord1.reworkQty=1; "Rework tracked separately")
ASSERT($ord1.scrapQty=1; "Scrap tracked separately")
ASSERT($ord1.acceptedQty=3; "Accepted finished qty = 4 - 1 = 3")

$res:=$prodSvc.createDispatch($ord1; 4; "Atelier Courier"; "TRK-99"; "Harbour House"; "dispatch")
ASSERT(Not($res.success); "Dispatch exceeding accepted qty (4 > 3) rejected")
ASSERT($res.error="dispatch_exceeds_accepted"; "dispatch_exceeds_accepted error returned")

$res:=$prodSvc.createDispatch($ord1; 2; "Atelier Courier"; "TRK-101"; "Harbour House"; "dispatch")
ASSERT($res.success; "Partial dispatch (2 of 3) accepted")
ASSERT($ord1.remainingDispatchQty=1; "Remaining dispatchable qty = 1")
LOG EVENT(Into system standard outputs; "T8_OK\n")
$results.tests.push({name: "rework_scrap_and_dispatch_cap"; ok: True})

// 9. Frozen spec revision snapshot unaffected by new catalogue revision
$origRevCode:=$ord1.specSnapshot.revCode
$prod:=ds.Products.query("sku = :1"; "CUR-SLATE-320").first()
$res:=$spec.createNewRevision($prod; {dropCm: 350; unitPriceGBP: 540; notes: "Updated drop for R3"}; "planner")
ASSERT($res.success; "Created new spec revision R3")
$ord1.reload()
ASSERT($ord1.specSnapshot.revCode=$origRevCode; "Order snapshot remained frozen at R2")
ASSERT(Num($ord1.specSnapshot.dropCm)=320; "Order snapshot drop remained 320cm")
LOG EVENT(Into system standard outputs; "T9_OK\n")
$results.tests.push({name: "frozen_spec_revision_snapshot"; ok: True})

// 10. Accepted quote -> production order conversion & duplicate guard
$quote:=ds.Quotations.query("quoteNumber = :1"; "QT-2026-0042").first()
ASSERT($quote#Null; "QT-2026-0042 exists")
$res:=$quoteSvc.convertToOrder($quote; Add to date(Current date; 0; 0; 21); "sales")
ASSERT($res.success; "Accepted quote converted to order")
$res:=$quoteSvc.convertToOrder($quote; Add to date(Current date; 0; 0; 21); "sales")
ASSERT(Not($res.success); "Duplicate quote conversion blocked")
LOG EVENT(Into system standard outputs; "T10_OK\n")
$results.tests.push({name: "quote_conversion_and_idempotency"; ok: True})

// 11. Preferences persistence outside business data
$res:=$prefSvc.save({appearance: "dark"; theme: "Indigo Mill"; accentHex: "#C59B5F"; density: "compact"})
ASSERT($res.success; "Preferences saved")
ASSERT($prefSvc.load().theme="Indigo Mill"; "Preferences reloaded accurately")
LOG EVENT(Into system standard outputs; "T11_OK\n")
$results.tests.push({name: "preferences_persistence"; ok: True})

// 12. External API parser validation + real HTTP probe (with safe fallback)
ASSERT($extSvc.parseFxResponse("{\"date\":\"2026-12-31\",\"rates\":{\"EUR\":1.18}}"; "EUR").valid; "FX parser accepts valid response")
ASSERT(Not($extSvc.parseFxResponse("{\"rates\":{\"EUR\":-1}}"; "EUR").valid); "FX parser rejects negative rate")
$fx:=$extSvc.fetchFxRate("EUR")
$holidays:=$extSvc.fetchPublicHolidays(Year of(Current date); "GB")
$climate:=$extSvc.fetchWorkshopClimate(50.15; -5.07)
LOG EVENT(Into system standard outputs; "T12_OK\n")
$results.tests.push({name: "external_apis"; ok: True; fxProvenance: $fx.provenance; holidayProvenance: $holidays.provenance; climateProvenance: $climate.provenance})

// 13. Generate all 4 numbered document snapshots
$outDir:=Folder(fk database folder).folder("docs").folder("samples")
If (Not($outDir.exists))
	$outDir.create()
End if 
$docs:=[]
LOG EVENT(Into system standard outputs; "T13_A:"+$outDir.path+"\n")
$docs.push($docSvc.issueJobTraveller($ord1; $outDir; "planner").docNumber)
LOG EVENT(Into system standard outputs; "T13_B\n")
$docs.push($docSvc.issueQualityRecord($ord1; $outDir; "quality_inspector").docNumber)
LOG EVENT(Into system standard outputs; "T13_C\n")
var $dn : cs.DispatchNotesEntity
$dn:=ds.DispatchNotes.query("orderID = :1"; $ord1.ID).first()
$docs.push($docSvc.issueDispatchNote($dn; $outDir; "dispatch").docNumber)
LOG EVENT(Into system standard outputs; "T13_D\n")
$docs.push($docSvc.issueQuotationDoc($quote; $outDir; "sales").docNumber)
LOG EVENT(Into system standard outputs; "T13_E\n")
ASSERT(ds.IssuedDocuments.all().length>=4; "All 4 document types snapshotted")
$results.tests.push({name: "document_generation"; ok: True; documents: $docs})

// 14. Search & KPIs sanity
$results.kpis:=$searchSvc.dashboardKpis()
ASSERT($searchSvc.searchOrders("Harbour"; "all").length>=1; "Search finds Harbour House order")
$results.tests.push({name: "search_and_kpis"; ok: True})

$results.status:="PASS"
var $reportFile : 4D.File
$reportFile:=$outDir.file("acceptance-report.json")
$reportFile.setText(JSON Stringify($results; *))
LOG EVENT(Into system standard outputs; "PASS: "+String($results.tests.length)+" test groups passed\n")
QUIT 4D
