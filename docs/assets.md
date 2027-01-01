# LoomLine — Visual Assets Inventory

Four bespoke, art-directed PNG illustrations (1536×1024, no embedded text) are stored in `site/public/images/` and shared across the Astro featured site and printable PDF brochure.

| Filename | Subject | Palette Notes | Usage |
|---|---|---|---|
| `loomline-hero.png` | Sunlit textile atelier with linen, indigo, terracotta, and sage rolls on oak shelving (negative space on left) | `#F5F0E8` linen, `#1D2939` indigo, `#B85C38` terracotta, `#6E7F6E` sage | Astro hero banner, brochure cover |
| `loomline-flow.png` | 5-stage isometric production flow: yarn cone → fabric roll with kraft tag → cutting table → pleated curtain → folded bundle with brass seal | Warm paper ground, brass accents | Astro workflow section, brochure spread |
| `loomline-dye-lots.png` | Macro overhead of three woven indigo-slate swatches showing subtle shade variation with linen, brass shears, and tape | `#1D2939` shades, `#C59B5F` brass | Dye-lot concession showcase |
| `loomline-desk.png` | Oak planning desk with terracotta wool, sage linen, cream bouclé, grid pattern sheet, T-square, chalk, brass ruler, kraft folder | Full Atelier Workbench palette | Brochure banner, Astro architecture/closing |

## Native 4D Runtime Screenshots & Document Previews

Captured from real running **4D 21.3 LTS** (`4D.app`, build `21.100719`) via `dialog_screenshot` (`DIALOG` + `CALL FORM` + `FORM SCREENSHOT`) against the seeded ORDA database, plus PNG page renders (`pdftoppm -png -r 160`) of the generated sample PDFs:

| Filename | Provenance | Description | Usage |
|---|---|---|---|
| `loomline-app-light.png` | Real 4D 21.3 LTS runtime (`Main` form, light) | Atelier Workbench showing live KPIs (`2`, `69.6`, `90.7`, `100`), persisted orders, and `WO-2026-0104` inspector | Astro site, brochure page 4, README |
| `loomline-app-dark.png` | Real 4D 21.3 LTS runtime (`Main` form, dark) | Same `Main` form rendered in dark `colorScheme` via `Project/Sources/styleSheets.css` | Astro site, brochure page 4, README |
| `doc-jt-2027-0001.png` | `pdftoppm` render of `docs/samples/JT-2027-0001.pdf` | Job Traveller with `CON-2026-0001` concession stamp and cutting plan lines | Astro site, brochure page 5 |
| `doc-qr-2027-0001.png` | `pdftoppm` render of `docs/samples/QR-2027-0001.pdf` | Finished-Product Quality Record with separate rework/scrap breakdown | Astro site, brochure page 5 |
| `doc-dn-2027-0001.png` | `pdftoppm` render of `docs/samples/DN-2027-0001.pdf` | Dispatch Note verified within accepted finished quantity | Astro site, brochure page 5 |
| `doc-qt-2026-0042.png` | `pdftoppm` render of `docs/samples/QT-2026-0042.pdf` | Customer Quotation with EUR FX conversion and holiday-adjusted lead time | Astro site, brochure page 5 |
