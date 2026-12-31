# LoomLine — Architecture

## Layered Native 4D Design

LoomLine strictly follows a layered native 4D project architecture with `compatibilityVersion: 2130` and `tokenizedText: false` (plain 4D Language without token suffixes, targeting 4D 21.3 LTS).

```
Project/
├── LoomLine.4DProject
└── Sources/
    ├── catalog.4DCatalog            # 21-table relational schema + indexes + relations
    ├── catalog_editor.json
    ├── folders.json
    ├── menus.json
    ├── roles.json
    ├── styleSheets.css              # Design tokens + light/dark mode rules
    ├── DatabaseMethods/
    │   └── onStartup.4dm            # Calls LoomLine_Start (non-blocking CALL WORKER pattern)
    ├── Classes/
    │   ├── FabricRollEntity.4dm     # Computed onHandM, reservedM, availableM, shadeSummary
    │   ├── ProductionOrderEntity.4dm# Computed stageLabel, remainingDispatchQty, hasOpenConcession
    │   ├── CuttingPlanEntity.4dm    # Computed yield/offcut/waste helpers
    │   ├── QuotationEntity.4dm      # Computed displayTotal, isExpired
    │   ├── InventoryService.4dm     # Roll receipts, ledger movements, reserve/release, shade-lot check
    │   ├── SpecService.4dm          # Versioned spec revisions & immutable snapshot builder
    │   ├── QuoteService.4dm         # Pricing, FX conversion, holiday lead-time, atomic quote→order
    │   ├── ProductionService.4dm    # Cutting plans, concessions, stage guards, quality events, dispatch
    │   ├── ExternalApiService.4dm   # Real HTTP client (Frankfurter, Nager.Date, Open-Meteo) + cache
    │   ├── DocumentService.4dm      # Numbered, versioned snapshots + print-ready HTML/PDF export
    │   ├── PreferencesService.4dm   # Theme, appearance, density, landing view outside business DB
    │   ├── AuditService.4dm         # Append-only audit log writer
    │   ├── SeedService.4dm          # Idempotent synthetic dataset + curtain dye-lot demo scenario
    │   └── SearchService.4dm        # Cross-entity ORDA search & analytics aggregations
    ├── Methods/
    │   ├── LoomLine_Start.4dm       # Canonical non-blocking startup window pattern
    │   ├── LoomLine_TestAll.4dm     # Automated acceptance suite (tool4d --startup-method)
    │   ├── LoomLine_SeedData.4dm    # Explicit safe seeding / reset entry point
    │   └── LoomLine_ExportSamples.4dm # Generates sample documents & JSON acceptance report via tool4d
    └── Forms/
        ├── Main/                    # Primary Atelier Workbench shell
        ├── QuoteBuilder/            # Quote creation, FX rate, holiday lead-time, convert to order
        ├── RollExplorer/            # Roll inventory + shade-lot compatibility explorer
        ├── CuttingPlan/             # Yield/offcut/waste calculator, concession banner, release guard
        ├── QualityRegister/         # Defects, rework/scrap separation, concessions approval
        ├── Walkthrough/             # Guided interactive end-to-end curtain scenario
        └── Preferences/             # Light/dark/system, named themes, density, landing view
```

## Explicit Exclusions Respected
- No 4D Web Server, REST Server, SQL Server, Qodly Pro, 4D Write Pro, 4D View Pro, licensed plugins, paid APIs, or JS/Electron primary UI.
- All persistence uses native 4D data files and ORDA (`ds.*`).
- All HTTP integration uses 4D's built-in HTTP client inside `ExternalApiService`.
- All preferences live outside the business database at `/DATA/userPreferences/loomline_prefs.json` (fallback `/PROJECT/Logs/loomline_prefs.json` in dataless mode).

## Transactional Integrity & Idempotency
Every multi-record workflow runs inside `START TRANSACTION` / `VALIDATE TRANSACTION` / `CANCEL TRANSACTION`:
- `QuoteService.convertToOrder()` — verifies `quoteState = "accepted"`, checks `idempotencyKey`, snapshots `SpecRevisions`, creates `ProductionOrders` + `OrderOperations`, marks quote `converted`.
- `InventoryService.reserveRolls()` — verifies derived usable length inside transaction, checks shade-lot compatibility, creates `RollReservations` or rolls back entirely if any roll is short or conflicts without concession.
- `ProductionService.releaseCuttingPlan()` — verifies no short roll, verifies shade-lot compatibility (or approved `Concession`), writes `CuttingLines` and sets plan `released`, logs audit entry.
- `ProductionService.advanceStage()` — checks every mandatory `OrderOperations` row for current stage is `complete` and no blocking defect/concession exists.
- `ProductionService.createDispatch()` — checks `dispatchedQty + qtyShipped <= acceptedQty`, updates order totals, issues `DispatchNotes`, snapshots `IssuedDocuments`.

## Concurrency Model & Limitations
- Uses ORDA optimistic locking (`save()` checks `status.success`) and handles `dk status stamp has changed`.
- Single-user desktop (`4D`) deployment is targeted; multi-user client-server conflict retry UI is deferred and documented in `docs/limitations.md`.
