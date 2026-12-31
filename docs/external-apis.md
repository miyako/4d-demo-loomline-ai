# LoomLine — External API Integrations

All external integrations are implemented in `Project/Sources/Classes/ExternalApiService.4dm` using 4D's native HTTP client. No paid APIs, keys, or third-party plugins are required.

**Core Integrity Guarantee:** Quotes, orders, roll balances, cutting plans, quality checks, and dispatches never depend on network availability. When offline or when an API times out, LoomLine falls back to cached `ExternalCache` entries (with clear provenance & retrieval timestamp) or explicit manual/offline defaults.

| Service | Purpose in LoomLine | Endpoint | Cache TTL |
|---|---|---|---|
| **Frankfurter** | Live FX conversion for international textile quotations & fabric supplier costing (`GBP` → `EUR`, `USD`, `JPY`, etc.) | `https://api.frankfurter.app/latest?from=GBP&to={currency}` | 24 hours |
| **Nager.Date** | Public holiday lookup so quoted lead times calculate genuine working days excluding bank holidays | `https://date.nager.at/api/v3/PublicHolidays/{year}/{countryCode}` | 30 days |
| **Open-Meteo** | Atelier / dispatch hub temperature & relative humidity reference for natural-fibre storage and cutting tolerance notes | `https://api.open-meteo.com/v1/forecast?latitude={lat}&longitude={lon}&current=temperature_2m,relative_humidity_2m` | 3 hours |

## Validation & Provenance
1. Check HTTP status code is `200` and response body parses as valid JSON.
2. Validate required numeric/array fields exist and are within sane bounds (e.g. FX rate > 0, humidity 0–100%).
3. Persist into `ExternalCache` with `cacheKey`, `providerName`, `endpointUrl`, `httpStatus`, `fetchedAt`, `expiresAt`, `payloadJson`, and `provenanceNote` (`live`, `cached`, or `offline-fallback`).
4. Never fabricate a live result: if a request fails and no cache exists, `provenanceNote` explicitly reports `offline-fallback` with `isLive: false`.
