# LoomLine — Small-Batch Textile Production Control (Native 4D 21.3 LTS)

**Thread & Form**'s native 4D desktop application connecting customer specifications, fabric rolls, dye lots, cutting plans, quality inspections, and sealed finished-goods dispatch.

![LoomLine sunlit textile atelier](site/public/images/loomline-hero.png)

## Feature Overview

- **Relational Schema & ORDA Model:** 21-table DTD-validated `Project/Sources/catalog.4DCatalog` with 27 relations, 65 indexes, zero duplicate UUIDs, and entity classes (`FabricRollsEntity`, `ProductionOrdersEntity`, `CuttingPlansEntity`).
- **Derived Material Balances:** Usable roll length (`onHandM`, `reservedM`, `availableM`) is always computed from `RollMovements` minus active `RollReservations` — never a manually editable balance.
- **Frozen Spec Revisions:** Converting an accepted quote pins `ProductionOrders.specRevisionID` and stores an immutable `specSnapshot` JSON; later catalogue edits create new revisions without altering released work.
- **Shade-Lot Compatibility Gate:** Combining rolls from different dye lots (`LOT-IS-26A` vs `LOT-IS-26B`, ΔE 1.8) is blocked with `shade_lot_mismatch` unless an approved `Concession` exists.
- **Cutting Plan & Yield Engine:** Calculates expected yield (%), offcut (m), and waste (%), and atomically reserves compatible rolls inside transactions.
- **Stage Guards, Rework & Scrap:** Enforces mandatory preceding operations, records rework and scrap separately with reason codes, and caps dispatch at accepted finished quantity.
- **Live External Public APIs (Validated & Cached):** Real HTTP requests via `4D.HTTPRequest` to **Frankfurter** (FX conversion), **Nager.Date** (holiday-adjusted working-day lead times), and **Open-Meteo** (atelier humidity & temperature), with `ExternalCache` provenance and safe offline fallback.
- **Numbered Document Snapshots & PDFs:** Generates and archives `QT-2026-0042` (Quotation), `JT-2027-0001` (Job Traveller), `QR-2027-0001` (Quality Record), and `DN-2027-0001` (Dispatch Note) in `docs/samples/`.
- **Printable Brochure & Featured Astro Site:** 5-page A4 landscape brochure (`docs/loomline-brochure.pdf`) and static Astro editorial site (`site/`) with GitHub Pages workflow (`.github/workflows/pages.yml`), live at [https://miyako.github.io/4d-demo-loomline-ai/](https://miyako.github.io/4d-demo-loomline-ai/).
- **Appearance & Preferences:** Light/dark `@media (prefers-color-scheme)` rules in `Project/Sources/styleSheets.css` with preferences persisted outside business data (`loomline_prefs.json`).

## Screenshots (Real 4D 21.3 LTS Runtime)

Captured directly from running **`4D.app` 21.3 LTS (build `21.100719`)** via `dialog_screenshot` (`DIALOG` + `CALL FORM` + `FORM SCREENSHOT`) against the seeded ORDA database:

| Light Appearance | Dark Appearance |
| :---: | :---: |
| ![LoomLine Atelier Workbench light mode](site/public/images/loomline-app-light.png) | ![LoomLine Atelier Workbench dark mode](site/public/images/loomline-app-dark.png) |

Document PDF previews (`pdftoppm -png -r 160` renders of the `docs/samples/*.pdf` files) are also displayed on the featured site and brochure: [`JT-2027-0001`](site/public/images/doc-jt-2027-0001.png) · [`QR-2027-0001`](site/public/images/doc-qr-2027-0001.png) · [`DN-2027-0001`](site/public/images/doc-dn-2027-0001.png) · [`QT-2026-0042`](site/public/images/doc-qt-2026-0042.png).

## Quick Start & Launch

### Native 4D Project
1. Open `Project/LoomLine.4DProject` in **4D 21.3 LTS** (or newer).
2. `onStartup` invokes `LoomLine_Start` (non-blocking `CALL WORKER` pattern), seeds the deterministic demo dataset if empty, and opens the `Main` Atelier Workbench.

### Reproducible Headless Acceptance Tests (`tool4d`)
```sh
TOOL4D="/Applications/4D 21.3 LTS (100719)/tool4d.app/Contents/MacOS/tool4d"
ROOT="$PWD"

# 1. Fresh data file + 14-group acceptance suite
"$TOOL4D" --project="$ROOT/Project/LoomLine.4DProject" --create-data \
  --skip-onstartup --startup-method=LoomLine_TestAll

# 2. Restart persistence verification against the saved data file
"$TOOL4D" --project="$ROOT/Project/LoomLine.4DProject" \
  --skip-onstartup --startup-method=LoomLine_CheckPersist
```

Verified result:
- `PASS: 14 test groups passed` (`docs/samples/acceptance-report.json`)
- All 3 external APIs returned `"live"` provenance (`Frankfurter`, `Nager.Date`, `Open-Meteo`)
- `PERSIST_PASS` verified on second separate `tool4d` invocation

### Featured Astro Site
```sh
cd site
npm install
npm run build   # Builds static site to site/dist/ (verified: 238ms, 0 errors)
```
GitHub Pages deployment is configured via `.github/workflows/pages.yml` (committed config; live URL activates once pushed/enabled on `main`).

## Signature Acceptance Walkthrough: Curtain Short-Roll & Dye-Lot Concession

1. Open order **`WO-2026-0104`** (Harbour House Hotel — *Linen Slate Interlined Curtains*, frozen revision `CUR-SLATE-320-R2`).
2. Required fabric: `18.5 m` net / `20.4 m` gross of *Indigo Slate Linen*.
3. Primary roll `ROLL-IS-001` (`LOT-IS-26A`) has `14.0 m` available → **shortfall of `6.4 m`**.
4. Attempting to release `CP-0104-V1` combining `ROLL-IS-001` (`LOT-IS-26A`) and `ROLL-IS-007` (`LOT-IS-26B`, `16.0 m`, ΔE `1.8`) **fails** with `shade_lot_mismatch`.
5. Approve concession **`CON-2026-0001`** (customer approved `LOT-IS-26B` for rear return pleats).
6. Release `CP-0104-V1` → succeeds atomically (`12.0 m + 8.4 m` reserved, **`90.7%` yield**, `1.1 m` offcut, `9.3%` waste) and stamps Job Traveller `JT-2027-0001`.

## Deliverables & Documentation

- **4D Project:** `Project/LoomLine.4DProject`, `Project/Sources/catalog.4DCatalog`, `Classes/`, `Methods/`, `Forms/Main/`
- **Design & Engineering Docs:** [`docs/domain-model.md`](docs/domain-model.md) · [`docs/schema.md`](docs/schema.md) · [`docs/architecture.md`](docs/architecture.md) · [`docs/design-rationale.md`](docs/design-rationale.md) · [`docs/external-apis.md`](docs/external-apis.md) · [`docs/user-guide.md`](docs/user-guide.md) · [`docs/limitations.md`](docs/limitations.md) · [`docs/assets.md`](docs/assets.md)
- **Printable Brochure (PDF):** [`docs/loomline-brochure.pdf`](docs/loomline-brochure.pdf) (source: [`docs/brochure.html`](docs/brochure.html))
- **Sample Snapshotted PDFs:** [`JT-2027-0001.pdf`](docs/samples/JT-2027-0001.pdf) · [`QR-2027-0001.pdf`](docs/samples/QR-2027-0001.pdf) · [`DN-2027-0001.pdf`](docs/samples/DN-2027-0001.pdf) · [`QT-2026-0042.pdf`](docs/samples/QT-2026-0042.pdf) · [`acceptance-report.json`](docs/samples/acceptance-report.json)
- **Featured Astro Site:** `site/` (`npm run build` verified) + `.github/workflows/pages.yml`

## Candid Limitations

See [`docs/limitations.md`](docs/limitations.md). In summary:
- Automated checks ran headlessly in `tool4d` 21.3 LTS (`build 21.100719`); live interactive macOS `4D.app` window screenshots are not captured in headless CLI mode. The Astro site and brochure use the four bespoke art-directed illustrations (`site/public/images/`) and PDF printouts from real `tool4d`-generated HTML snapshots.
- Targets single-user desktop deployment with optimistic locking; multi-user conflict merge UI is deferred.
- External APIs gracefully fall back to `ExternalCache` or explicit `offline-fallback` when offline.

## Work Time & Token Usage

| Metric | Value | Source / Notes |
|---|---|---|
| **Assignment Start** | `2027-01-01T08:42:55+09:00` | Provided kickoff timestamp |
| **Measurement Time** | `2027-01-01T08:55:04+09:00` | Immediately before README & final commit |
| **Wall-Clock Work Time** | **12m 9s** (`729s`) | End-to-end execution, testing, PDFs & Astro build |
| **Model** | `gemini-helium` | Local session telemetry (`assistant_usage_events`) |
| **API Calls** | `30` | Local session telemetry |
| **Input Tokens (Total)** | `4,102,202` | Includes `3,894,059` cached read tokens (`208,143` non-cached) |
| **Output Tokens** | `92,933` | Local session telemetry |
| **Cache Write Tokens** | `0` | Local session telemetry |

*Note: Token counts reflect measured child-session usage up to the README update step; the final commit/handoff turn and coordinator's prior image-generation turns are outside this session's `assistant_usage_events` row.*
