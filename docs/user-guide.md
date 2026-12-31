# LoomLine — User Guide & Acceptance Walkthrough

## Quick Start
1. Open `Project/LoomLine.4DProject` in **4D 21.3 LTS** (or newer).
2. On first launch, `onStartup` invokes `LoomLine_Start` and seeds the deterministic synthetic dataset if empty.
3. Run the guided walkthrough from the navigation rail (**Walkthrough**) to step through the full curtain dye-lot concession scenario.

## Required Demonstration Scenario: Curtain Short-Roll & Dye-Lot Concession
1. **Locate Order `WO-2026-0104`** (Harbour House Hotel — *Linen Slate Interlined Curtains*, SKU `CUR-SLATE-320`, frozen spec revision `R2`).
2. **Inspect Required Fabric:** The cutting plan requires `18.5 m` net / `20.4 m` gross of *Indigo Slate* (`#1D2939`).
3. **Check Allocated Rolls:**
   - Primary roll `ROLL-IS-001` (Dye Lot `LOT-IS-26A`) has only `14.0 m` available → **shortfall of `6.4 m`**.
   - Secondary roll `ROLL-IS-007` (Dye Lot `LOT-IS-26B`, ΔE `1.8` slight warmth shift) has `16.0 m` available.
4. **Trigger Shade-Lot Warning:** Attempting to release the revised cutting plan combining `LOT-IS-26A` and `LOT-IS-26B` without authorisation is **blocked** by `ProductionService.releaseCuttingPlan()` with a structured `shade_lot_mismatch` error.
5. **Record Authorised Concession:** Create and approve concession `CON-2026-0001` citing customer approval for rear-pleat placement of `LOT-IS-26B`.
6. **Release Revised Plan:** Re-run release → succeeds inside a transaction, computes expected yield (`90.7%`), offcut (`1.1 m`), and waste (`9.3%`), reserves both rolls, and stamps the concession onto the **Job Traveller (`JT-2026-0104`)**.

## Core Workflows
- **Specifications & Revisions:** Editing a product generates a new `SpecRevisions` row; existing orders retain their frozen `specRevisionID` and `specSnapshot`.
- **Quotations:** Build priced quotes with BOM material + labour assumptions, optional live FX via Frankfurter, and holiday-adjusted working-day lead times via Nager.Date.
- **Roll Inventory & Movements:** Receive rolls into quarantine or available status; all balances derive from `RollMovements` minus active `RollReservations`.
- **WIP Stage Tracking:** Advance orders through `released → cutting → sewing → finishing → inspection → packing → dispatched` only after mandatory operations and checks finish.
- **Defects, Rework & Scrap:** Log `reworkQty` and `scrapQty` separately with reason codes against the exact operation.
- **Documents & PDFs:** Issue numbered, snapshotted **Quotations**, **Job Travellers**, **Quality Records**, and **Dispatch Notes** and export printable PDFs.
