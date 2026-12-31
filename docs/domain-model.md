# LoomLine — Domain Model

**Business:** Thread & Form (small-batch made-to-order upholstery, curtains, and short-run fabric collections)  
**Product:** LoomLine — native 4D production-control desktop application

## 1. Business Actors & Responsibilities

| Actor | Primary Responsibilities | Key Screens |
|---|---|---|
| **Production Planner** | Releases accepted quotes into production orders, monitors WIP board, resolves scheduling/material conflicts, signs off revised cutting plans. | Order Book, WIP Board, Schedule, Exceptions |
| **Sales Coordinator** | Maintains customer records, builds quotations with dimensions/options/FX pricing/holiday-adjusted lead times, records acceptance. | Quote Builder, Customers, Order Book |
| **Stores Operator** | Receives fabric rolls & trims with supplier lot, dye lot, shade, width, length, rack location, and inspection status; performs roll movements and reserves compatible rolls. | Roll Inventory, Shade-Lot Explorer |
| **Cutting-Room Lead** | Builds cutting plans from allocated rolls, calculates expected yield/offcut/waste, releases plans, records actual cut length and remnants. | Cutting Plan, Job Traveller |
| **Quality Inspector** | Executes mandatory stage checks, records defects, rework, scrap (separately), approves/rejects dye-lot concessions, signs finished-product quality records. | Defect/Rework Register, Quality Record |
| **Dispatch Clerk** | Packs accepted finished units, verifies accepted-quantity cap, issues numbered dispatch notes and confirms shipment. | Dispatch, Order Book |

## 2. Principal Entities & Relationships

```mermaid
erDiagram
  Customers ||--o{ Quotations : requests
  Products ||--o{ SpecRevisions : versions
  SpecRevisions ||--o{ BomItems : requires
  SpecRevisions ||--o{ RouteOps : defines
  Quotations ||--o{ QuoteLines : contains
  Quotations ||--o| ProductionOrders : converts_to
  ProductionOrders }o--|| SpecRevisions : freezes
  Products ||--o{ FabricRolls : stocked_as
  DyeLots ||--o{ FabricRolls : groups
  FabricRolls ||--o{ RollMovements : ledger
  ProductionOrders ||--o{ RollReservations : reserves
  FabricRolls ||--o{ RollReservations : allocated_from
  ProductionOrders ||--o{ Concessions : authorises
  ProductionOrders ||--o{ CuttingPlans : plans
  CuttingPlans ||--o{ CuttingLines : cuts
  FabricRolls ||--o{ CuttingLines : consumes
  ProductionOrders ||--o{ OrderOperations : tracks
  OrderOperations ||--o{ QualityEvents : records
  ProductionOrders ||--o{ DispatchNotes : ships
  ProductionOrders ||--o{ IssuedDocuments : snapshots
```

### Additional Supporting Entities
- `AuditLogs` — immutable append-only audit trail for state transitions, concessions, roll movements, dispatches, and document issuance.
- `ExternalCache` — cached HTTP responses from Frankfurter, Nager.Date, and Open-Meteo with URL, retrieval timestamp, HTTP status, provenance, and expiry.

## 3. Lifecycles & State Transitions

### Quotation (`Quotations.quoteState`)
`draft` → `sent` → `accepted` → `converted` (terminal)  
`draft` | `sent` → `declined` | `expired` (terminal)

### Production Order (`ProductionOrders.orderStage`)
`released` → `cutting` → `sewing` → `finishing` → `inspection` → `packing` → `dispatched` (terminal)  
- Cannot enter next stage until all mandatory `OrderOperations` for the current stage are `complete` and no blocking `open` defect/concession remains.
- Partial completion is supported per operation (`qtyCompleted`, `qtyRework`, `qtyScrap`).

### Fabric Roll (`FabricRolls.rollState`)
`quarantine` → `available` → `allocated` → `consumed` | `remnant` | `scrapped`  
- Available usable length is **never** a manually editable column: it is always derived as:
  `SUM(RollMovements.lengthDeltaM) - SUM(RollReservations.reservedLengthM WHERE resState = 'active')`

### Cutting Plan (`CuttingPlans.planState`)
`draft` → `released` → `completed` | `superseded`  
- Cannot transition to `released` if allocated rolls span >1 dye lot without an `approved` `Concession` covering the affected order and lot pair.
- Cannot transition to `released` if allocated usable length < required gross cut length.

### Concession (`Concessions.concessionState`)
`pending` → `approved` | `rejected`  
- Approval requires `approvedBy`, `approvedOn`, and `rationaleText`.

### Quality Event (`QualityEvents.eventKind`)
`defect` | `rework` | `scrap` | `inspection_pass` | `inspection_fail`  
- Rework and scrap are stored as separate numeric quantities (`reworkQty`, `scrapQty`) with explicit reason codes (`reasonCode`).

### Dispatch Note (`DispatchNotes.dispatchState`)
`draft` → `issued` → `delivered`  
- Total dispatched quantity across all non-cancelled notes for an order **cannot exceed** `acceptedQty`.

## 4. Mandatory Domain Rules & Invariants

1. **Derived Material Availability** — computed dynamically from `RollMovements` ledger + active `RollReservations`. No editable balance field exists.
2. **Frozen Specification Revision** — converting an accepted quote pins `ProductionOrders.specRevisionID` and stores `specSnapshot` JSON alongside the immutable `SpecRevisions` row. Editing a product creates a *new* revision; released orders remain unchanged.
3. **Shade-Lot Compatibility Gate** — allocating or releasing a cutting plan combining rolls from different `DyeLots` fails with a structured warning unless an `approved` `Concession` matches the order and conflicting dye lots.
4. **Stage-Transition Guard** — advancing a production order checks mandatory preceding operations (`isMandatory = true`, `opState = "complete"`) and quality checks inside a transaction.
5. **Separate Rework & Scrap Accounting** — `reworkQty` and `scrapQty` are separate non-negative fields with separate reason codes; rework keeps units in progress, scrap reduces good yield.
6. **Dispatch Quantity Cap** — `SUM(existing qtyShipped) + newDispatchQty <= ProductionOrders.acceptedQty`.
7. **Idempotency & Rollback** — quote conversion, roll reservation, cutting-plan release, and dispatch issuance run inside `START TRANSACTION` / `VALIDATE TRANSACTION` / `CANCEL TRANSACTION`. Duplicate quote conversion or duplicate idempotency key is rejected cleanly.

## 5. Key Calculations

- **Roll On-Hand Length (m)** = `SUM(RollMovements.lengthDeltaM)`
- **Roll Reserved Length (m)** = `SUM(RollReservations.reservedLengthM WHERE resState = 'active')`
- **Roll Usable Available (m)** = `Roll On-Hand - Roll Reserved`
- **Cutting Plan Expected Yield (%)** = `(requiredNetM / plannedGrossM) * 100`
- **Cutting Plan Offcut (m)** = `plannedGrossM - requiredNetM - trimAllowanceM`
- **Cutting Plan Waste (%)** = `((plannedGrossM - requiredNetM) / plannedGrossM) * 100`
- **Material Cost / Unit** = `SUM(BomItems.qtyPerUnit * unitCostGBP)`
- **Quote FX Total** = `subtotalGBP * fxRateUsed` (from Frankfurter API or cached fallback with provenance)
- **Estimated Delivery Date** = `addWorkingDays(startDate, leadWorkingDays, countryHolidays)` (using Nager.Date public holidays when available)
- **Accepted Finished Qty** = `completedQty - scrapQty - openReworkQty` (bounded `>= 0`)
- **On-Time Delivery (%)** = `COUNT(dispatchedOn <= dueOn) / COUNT(dispatchedOrders) * 100`

## 6. Historical Snapshots & Documents

Four substantial numbered, versioned, printable PDF documents backed by `IssuedDocuments`:
1. **Customer Quotation** (`QT-YYYY-NNNN`) — priced spec, FX conversion note, holiday-adjusted lead time, terms.
2. **Job Traveller** (`JT-YYYY-NNNN`) — frozen spec revision, BOM, allocated rolls with dye lots, cutting plan, concession stamp, operation sign-off boxes.
3. **Finished-Product Quality Record** (`QR-YYYY-NNNN`) — inspection results, defect/rework/scrap breakdown, concession reference, inspector sign-off.
4. **Dispatch Note** (`DN-YYYY-NNNN`) — accepted finished qty, shipped qty, balance remaining, lot traceability, delivery address.

Each issued document stores a frozen JSON snapshot (`payloadSnapshot`) so reprints always reproduce the exact issued figures regardless of later catalogue or rate changes.
