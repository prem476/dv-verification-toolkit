# Architecture and signal flow

## Write
1. AWVALID/AWREADY captures the byte address; WVALID/WREADY captures data and WSTRB independently.
2. The DUT waits for both buffered halves. A valid aligned address updates selected bytes; an invalid address leaves registers untouched.
3. BVALID and BRESP remain stable through any backpressure. Completion is BVALID && BREADY.
4. Monitor associates exactly one AW and one W with B. It publishes one write item.

Example A: AW handshake, three cycles later W handshake. Example B: W handshake, three cycles later AW handshake. Neither requires the other VALID to be asserted first.

## Read
1. ARVALID && ARREADY captures the address and samples data/error.
2. RVALID holds data and response until RREADY.
3. Monitor emits a read item, checked against expected register contents.

## Component roles

| Component | Responsibility |
|---|---|
| Item | Operation, address, payload, mask, timing knobs and observed response |
| Sequence | Directed masks/order/error tests or randomized write/read pairs |
| Driver | Drives VALID and payload on falling edges; samples handshakes using monitor clocking block |
| Monitor | Reconstructs completed transactions, actual AW/W order and response stalls |
| Scoreboard | Predicts legal responses, applies byte writes, compares read data and transaction counts |
| Subscriber | Samples only observed completions, including mask/order cross |
| Agent | Active/passive topology; active driver + sequencer + monitor |
| Environment | Connects analysis fanout to scoreboard and coverage |
| Base test | Objection lifetime, sequence start, final expected count |
| Top | Clock, initial reset, DUT, interface, assertions, config DB |

The scoreboard models write commit at B handshake, not internal write-update cycle; that is valid for the serialized stimulus generated here, not arbitrary concurrent masters. Initial reset only in UVM; extend scoreboard reset handling before adding in-flight reset scenarios.
