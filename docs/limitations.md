# LoomLine — Candid Limitations & Deferred Work

This document records real constraints and what was deferred for this demonstration build:

1. **Headless GUI Capture:** Automated validation in this environment runs via `tool4d` (headless 4D 21.3 LTS build 21.100719), which validates project loading, catalog/ORDA execution, transactions, document generation, and automated acceptance tests. Native macOS `4D.app` interactive window screenshots cannot be captured headlessly without an active desktop session; the Astro site and brochure clearly label the four bespoke art-directed graphics as illustrations and static HTML/PDF printouts rather than live macOS window captures.
2. **PDF Generation Engine in Headless Mode:** `DocumentService` writes self-contained print-ready HTML documents (with frozen snapshots) that render identically across platforms; sample PDFs in `docs/samples/` are printed from those exact generated HTML snapshots via headless Chromium/print tooling.
3. **Single-User Desktop Target:** Optimistic locking (`save()` status checks) protects against stale writes, but multi-user conflict-resolution merge UI and server deployment are deferred.
4. **Offline External API Mode:** When network access is restricted, Frankfurter, Nager.Date, and Open-Meteo calls gracefully fall back to cached `ExternalCache` entries or explicit offline defaults flagged with `provenanceNote: "offline-fallback"`. No fabricated "live" responses are ever emitted.
5. **Hero Component:** The optional `mesopelagique/Hero` shared-element transition library is intentionally omitted to keep the project dependency-free and self-contained.
