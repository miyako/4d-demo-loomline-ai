# LoomLine — Relational Schema (`catalog.4DCatalog`)

All tables have a single-field Longint auto-increment primary key (`ID`, `type="4"`, `autosequence="true"`, `unique="true"`, `not_null="true"`), deterministic 32-hex UUIDs (`A` table, `B` base, `C` index, `D` relation, `F` field), and proper foreign-key indexes (`type="3"` Cluster B-tree).

Reserved 4D words (`Date`, `Time`, `Type`, `Length`, `String`, `Log`, `Form`, `Field`, `Table`, `Round`, `Mod`, etc.) are deliberately avoided in all table and field names.

| # | Table | Purpose | Key Columns | Relations |
|---|---|---|---|---|
| 1 | `Customers` | Client accounts for quotes & orders | `ID`, `customerCode` (U), `companyName`, `contactName`, `email`, `countryCode`, `currencyCode`, `addressText`, `notes` | 1→N `Quotations`, 1→N `ProductionOrders` |
| 2 | `Products` | Product catalogue master | `ID`, `sku` (U), `title`, `category`, `fabricFamily`, `defaultWidthCm`, `defaultCurrency`, `labourRatePerHr`, `isActive`, `latestRevNum` | 1→N `SpecRevisions`, 1→N `FabricRolls`, 1→N `DyeLots` |
| 3 | `SpecRevisions` | Immutable versioned product specs | `ID`, `productID` (FK), `revNumber`, `revCode` (U), `widthCm`, `dropCm`, `patternRepeatCm`, `toleranceMm`, `labourHours`, `unitPriceGBP`, `isFrozen`, `createdOn`, `notes` | N→1 `Products`, 1→N `BomItems`, 1→N `RouteOps`, 1→N `ProductionOrders`, 1→N `QuoteLines` |
| 4 | `BomItems` | Standard material requirements per spec rev | `ID`, `specRevisionID` (FK), `itemCode`, `itemLabel`, `materialKind`, `qtyPerUnit`, `unitName`, `unitCostGBP`, `wastagePct` | N→1 `SpecRevisions` |
| 5 | `RouteOps` | Standard routing operations per spec rev | `ID`, `specRevisionID` (FK), `seqNo`, `stageName`, `opName`, `stdMinutes`, `isMandatory`, `checkRequired` | N→1 `SpecRevisions` |
| 6 | `DyeLots` | Dye-lot master for shade compatibility | `ID`, `lotCode` (U), `productID` (FK), `shadeName`, `shadeHex`, `supplierName`, `dyedOn`, `deltaE`, `notes` | N→1 `Products`, 1→N `FabricRolls` |
| 7 | `FabricRolls` | Physical fabric rolls & trims | `ID`, `rollCode` (U), `productID` (FK), `dyeLotID` (FK), `supplierLot`, `shadeCode`, `widthCm`, `originalLengthM`, `rackLocation`, `inspectionState`, `rollState`, `receivedOn`, `unitCostPerM`, `notes` | N→1 `Products`, N→1 `DyeLots`, 1→N `RollMovements`, 1→N `RollReservations`, 1→N `CuttingLines` |
| 8 | `RollMovements` | Immutable stock movement ledger (source of truth) | `ID`, `fabricRollID` (FK), `orderID` (FK, opt), `movementKind`, `lengthDeltaM`, `occurredOn`, `actorName`, `referenceCode`, `reasonText`, `idempotencyKey` (U) | N→1 `FabricRolls`, N→1 `ProductionOrders` |
| 9 | `Quotations` | Customer quotations | `ID`, `quoteNumber` (U), `customerID` (FK), `quoteState`, `currencyCode`, `fxRateUsed`, `fxSource`, `quoteDate`, `validUntil`, `leadWorkingDays`, `estimatedDelivery`, `subtotalGBP`, `totalForeign`, `notes`, `idempotencyKey` (U) | N→1 `Customers`, 1→N `QuoteLines`, 1→N `ProductionOrders` |
| 10 | `QuoteLines` | Priced lines on a quotation | `ID`, `quotationID` (FK), `specRevisionID` (FK), `lineNo`, `descriptionText`, `qty`, `unitMaterialGBP`, `unitLabourGBP`, `unitPriceGBP`, `lineTotalGBP`, `optionsText` | N→1 `Quotations`, N→1 `SpecRevisions` |
| 11 | `ProductionOrders` | Released manufacturing work orders | `ID`, `orderNumber` (U), `quotationID` (FK, opt), `customerID` (FK), `specRevisionID` (FK), `orderStage`, `priority`, `orderedQty`, `completedQty`, `reworkQty`, `scrapQty`, `acceptedQty`, `dispatchedQty`, `dueOn`, `releasedOn`, `dispatchedOn`, `specSnapshot`, `notes`, `idempotencyKey` (U) | N→1 `Customers`, N→1 `Quotations`, N→1 `SpecRevisions`, 1→N `RollReservations`, 1→N `Concessions`, 1→N `CuttingPlans`, 1→N `OrderOperations`, 1→N `QualityEvents`, 1→N `DispatchNotes`, 1→N `IssuedDocuments` |
| 12 | `RollReservations` | Soft/hard roll allocations to orders | `ID`, `orderID` (FK), `fabricRollID` (FK), `reservedLengthM`, `resState`, `createdOn`, `releasedOn`, `actorName`, `notes` | N→1 `ProductionOrders`, N→1 `FabricRolls` |
| 13 | `Concessions` | Authorised deviations (e.g. dye-lot mixing) | `ID`, `concessionCode` (U), `orderID` (FK), `concessionKind`, `dyeLotCodes`, `summaryText`, `rationaleText`, `concessionState`, `requestedBy`, `requestedOn`, `approvedBy`, `approvedOn` | N→1 `ProductionOrders` |
| 14 | `CuttingPlans` | Planned & actual yield calculations | `ID`, `planCode` (U), `orderID` (FK), `versionNo`, `planState`, `requiredNetM`, `plannedGrossM`, `trimAllowanceM`, `expectedYieldPct`, `expectedOffcutM`, `expectedWastePct`, `actualConsumedM`, `actualRemnantM`, `hasLotMix`, `concessionID` (FK, opt), `releasedOn`, `completedOn`, `notes` | N→1 `ProductionOrders`, 1→N `CuttingLines` |
| 15 | `CuttingLines` | Per-roll cutting allocations & actuals | `ID`, `cuttingPlanID` (FK), `fabricRollID` (FK), `plannedCutM`, `actualCutM`, `remnantM`, `wasteM`, `dyeLotCode` | N→1 `CuttingPlans`, N→1 `FabricRolls` |
| 16 | `OrderOperations` | Instantiated routing steps per order | `ID`, `orderID` (FK), `seqNo`, `stageName`, `opName`, `isMandatory`, `checkRequired`, `opState`, `qtyCompleted`, `qtyRework`, `qtyScrap`, `operatorName`, `completedOn`, `notes` | N→1 `ProductionOrders`, 1→N `QualityEvents` |
| 17 | `QualityEvents` | Defects, rework, scrap & inspections | `ID`, `orderID` (FK), `orderOpID` (FK, opt), `eventKind`, `severity`, `defectQty`, `reworkQty`, `scrapQty`, `reasonCode`, `detailText`, `inspectorName`, `recordedOn`, `resolvedFlag` | N→1 `ProductionOrders`, N→1 `OrderOperations` |
| 18 | `DispatchNotes` | Numbered finished-goods dispatch notes | `ID`, `dispatchNumber` (U), `orderID` (FK), `dispatchState`, `qtyShipped`, `carrierName`, `trackingRef`, `shippedOn`, `recipientText`, `notes`, `idempotencyKey` (U) | N→1 `ProductionOrders` |
| 19 | `IssuedDocuments` | Historical snapshots of issued documents | `ID`, `docNumber` (U), `docKind`, `versionNo`, `orderID` (FK, opt), `quotationID` (FK, opt), `issuedOn`, `issuedBy`, `pdfPath`, `payloadSnapshot` | N→1 `ProductionOrders`, N→1 `Quotations` |
| 20 | `ExternalCache` | Cached public API responses + provenance | `ID`, `cacheKey` (U), `providerName`, `endpointUrl`, `httpStatus`, `fetchedAt`, `expiresAt`, `payloadJson`, `provenanceNote` | — |
| 21 | `AuditLogs` | Immutable operational audit trail | `ID`, `entityName`, `entityID`, `actionName`, `actorName`, `occurredAt`, `detailText` | — |

## Snapshot Justifications

- **`ProductionOrders.specSnapshot`** — preserves the exact frozen product dimensions, tolerances, BOM items, and routing operations at the moment a quote is converted. Later edits to `Products` create a new `SpecRevisions` row and never mutate released orders.
- **`Quotations.fxRateUsed` / `fxSource`** — records the exact exchange rate used when quoting in a foreign currency so historical quote values never drift when FX rates change.
- **`IssuedDocuments.payloadSnapshot`** — preserves the complete document payload so reprints always reproduce the exact issued figures.

## Validation

Validate the catalog with:
```sh
xmllint --noout --nonet --dtdvalid /Users/miyako/.copilot/repos/skills/4d-skills/schemas/4dcatalog/base.dtd Project/Sources/catalog.4DCatalog
```
And verify zero duplicate UUIDs across `<base>`, `<table>`, `<field>`, `<index>`, and `<relation>`.
