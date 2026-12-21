# Verification plan

Status labels: **provided** = implementation included, not an executed HDL pass. See VALIDATION for actual evidence.

| ID | Scenario | Portable | UVM | Check |
|---|---|---|---|---|
| T01 | Read all 16 registers after reset | Provided | Directed | Zero data + OKAY |
| T02 | Full write then read | Provided | Directed | Exact readback |
| T03 | All 16 WSTRB masks | Provided | Directed | Per-byte update including no-op |
| T04 | AW first, W first, same-cycle | Provided | Directed | Response and data; UVM order coverage |
| T05 | B/R response backpressure | Provided | Directed/random | Stable response and data |
| T06 | Misaligned write/read | Provided | Directed/random | SLVERR, zero invalid read |
| T07 | Outside decoded region | Provided | Directed/random | SLVERR; valid registers unaffected |
| T08 | Random write/read pairs | Provided | Random | Seeded reference-model comparison |
| T09 | Idle reset after traffic | Provided | Planned | All registers zero |
| T10 | Input/output stability | Not full SVA | SVA provided | VALID + payload retention while stalled |
| T11 | Missing/duplicate responses | Watchdog | Monitor + count | No pending requests, expected count |
| T12 | Overlapping read and write | Directed corners | Planned | Old-data collision; independent B/R stalls; R snapshot stability |
| T13 | Mid-transaction reset | Directed corners | Planned | Orphan AW/W discarded; stalled B/R flushed; no ghost responses; recovery |
| T14 | Formal protocol compliance | Planned | Planned | Full protocol checker + assumptions |
| T15 | Overlapping invalid read/write | Directed corners | Planned | Independent stable SLVERR responses and no alias mutation |

Functional coverage samples operation, address validity, write mask, response, actual AW/W order and response stall. Crosses: operation × address validity; write mask × order. Coverage targets are proposed (all defined bins for directed suite plus reasonable random distribution); no measured percentage is claimed.

For signoff-quality extension: add separate request/response queues, concurrent traffic, protocol causality assertions, reset-aware prediction, fault injection, vendor VIP comparison and code/functional coverage closure.
