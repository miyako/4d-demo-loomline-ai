## 4. LoomLine --- small-batch textile production

**Business:** Thread & Form is a small textile manufacturer producing
made-to-order upholstery, curtains, and short-run fabric collections. It
needs to connect customer specifications to material consumption,
production stages, quality checks, and delivery commitments.

**Product objective:** Build a production-control application that
manages quotes, bills of material, fabric rolls, dye lots, work orders,
cutting plans, sewing operations, quality inspections, and
finished-goods dispatch.

**Core users:** Production planner, sales coordinator, stores operator,
cutting-room lead, quality inspector, dispatch clerk.

**Principal workflows:** 1. Maintain product specifications, dimensions,
patterns, tolerances, operations, and standard material requirements. 2.
Create customer quotations with quantities, options, lead time, and
priced material/labour assumptions. 3. Convert an accepted quote into a
production order with a frozen specification revision. 4. Receive fabric
rolls and trims with supplier lot, shade, width, length, inspection
status, and storage location. 5. Allocate compatible rolls to jobs. Warn
about shade-lot mixing and insufficient usable length. 6. Create cutting
plans that calculate expected yield, offcut, and waste; record actual
consumption and remnants. 7. Track work through cutting, sewing,
finishing, inspection, packing, and dispatch. 8. Record defects, rework,
scrap, and concessions against the affected operation and batch. 9.
Produce a job traveller and a finished-product quality record.

**Rules the application must enforce:** - Material availability is based
on roll movements and reservations, not a manually editable balance. - A
production order uses a frozen specification revision; later catalogue
edits do not change work already released. - Rolls with incompatible
shade lots cannot be combined without an explicit authorised
concession. - A job cannot pass a stage until mandatory preceding
operations and checks are complete. - Rework and scrap must be recorded
as separate quantities and reasons. - Dispatch quantity cannot exceed
accepted finished quantity.

**Key screens and outputs:** Order book; quote builder; production
schedule; roll inventory; shade-lot explorer; cutting plan;
work-in-progress board; defect/rework register; job traveller; dispatch
note; yield and on-time delivery reports.

**Demonstration scenario:** A curtain order requires a particular fabric
shade. The first roll is short, and a second roll is available but from
a different dye lot. The system warns against mixing, shows the
shortfall, and records an approved concession before the revised cutting
plan is released.

**Acceptance evidence:** Material reservation and rollback; shade
compatibility; yield calculations; stage-transition guards; partial
completion; defect/rework accounting; dispatch limits; specification
revision snapshot; restart persistence.
