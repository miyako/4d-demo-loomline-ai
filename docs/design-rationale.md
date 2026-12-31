# LoomLine — Design Rationale

## Two UI Concepts Considered

### Concept A: Tabular Production Ledger
A dense, spreadsheet-style single-window ledger modeled after traditional MRP/ERP terminals.
- **Pros:** High row density; familiar to power planners entering dozens of lines quickly.
- **Cons:** Obscures physical textile concerns (dye-lot shade comparison, cutting-plan yield vs offcut, stage progression). Weak spatial hierarchy; feels generic rather than tailored to Thread & Form.

### Concept B: Atelier Workbench (Selected)
A calm, tactile master-detail desktop workbench with a left navigation rail, live KPI strip, searchable ORDA list boxes, a structured contextual inspector panel on the right, and dedicated workflow sheets (`QuoteBuilder`, `RollExplorer`, `CuttingPlan`, `QualityRegister`, `Walkthrough`).
- **Pros:**
  - Directly echoes a textile studio's cutting table and swatch board.
  - Surfaces the dye-lot warning and concession gate immediately alongside the cutting plan.
  - Clean separation of navigation, real-time search/list, and inspector actions.
  - Keeps dense data scannable while reserving editorial breathing room for material metadata and visual swatch tokens.
- **Cons:** Requires slightly more vertical/horizontal screen real estate (designed for 1280×800+, resizable down to 1024×700).

## Visual Identity & Palette
Derived from natural linen, dyed indigo, raw clay, workshop sage, and brass shears:

| Token | Hex | Role |
|---|---|---|
| Linen Ground | `#F5F0E8` | Light-mode canvas / brochure background |
| Deep Indigo-Slate | `#1D2939` | Primary typography, navigation rail, dark-mode base |
| Terracotta | `#B85C38` | Alerts, dye-lot mismatch warnings, primary emphasis |
| Sage | `#6E7F6E` | Approved states, accepted yields, healthy stock |
| Brass | `#C59B5F` | Subtle accents, active borders, concessions & seals |

## Appearance & Print Separation
- Light and dark appearances are handled centrally via `Project/Sources/styleSheets.css` using `@media (prefers-color-scheme: light|dark)` and named themes persisted in `loomline_prefs.json` outside business data.
- Named themes supported: **Atelier Linen** (default), **Indigo Mill**, and **Botanical Sage**.
- Printed documents (Job Traveller, Quality Record, Dispatch Note, Customer Quotation) use a fixed, high-contrast paper stylesheet completely independent of the active UI appearance.

## Bespoke Graphics
Four art-directed, text-free 1536×1024 PNG illustrations anchor the brochure and Astro featured site:
- `loomline-hero.png` — Sunlit textile atelier with linen, indigo, terracotta, and sage rolls on oak shelving.
- `loomline-flow.png` — 5-stage isometric production flow: yarn cone → fabric roll → cutting table → pleated curtain → folded bundle.
- `loomline-dye-lots.png` — Macro overhead of three woven indigo-slate swatches showing subtle shade variation alongside brass shears.
- `loomline-desk.png` — Studio planning desk with terracotta wool, sage linen, cream bouclé, grid sheet, T-square, chalk, and brass ruler.
