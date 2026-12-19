# X12O — Match Command Catalogue
## STEP 05 · GDD v2.0 · Baseline-1

**Status: PROPOSED DOMAIN CATALOG — NOT A FINAL WIRE SCHEMA.** Commands express player intent, never assert success. This catalogue does not add mechanics or decide unresolved costs, timing, range, queue or cancellation rules.

## 1. Shared command envelope
Conceptual fields: commandId (idempotency key), matchId, expectedBaselineId, expectedContentHash, clientSequence (diagnostic/order hint), commandType and typed payload. Authenticated session determines player identity. Client timestamp is diagnostic only and never determines legality/order.

## 2. Proposed command families

| Family | Command | Minimum intent payload |
|---|---|---|
| Army | MoveSquad | squad ID, destination region/path intent |
| Army | SetSquadTarget | squad ID, target entity/region |
| Army | ChangeSquadStance | squad ID, stance ID; only if GDD supports it |
| Economy | AssignWorker | worker/entity ID and assignment target; only if applicable |
| Buildings | ConstructBuilding | region ID, building definition ID, placement slot |
| Buildings | UpgradeBuilding | building ID |
| Buildings | RepairBuilding | building ID |
| Buildings | CancelBuildingJob | building ID, job ID |
| Recruitment | RecruitSquad | facility ID, squad definition ID, permitted quantity |
| Recruitment | CancelRecruitment | facility ID, job ID |
| Cards | PlayCard | card definition ID, legal targets and typed choices |
| Cards | CancelCardAction | action/entity ID; only where GDD allows |
| Empire | InitiateCoreAction | action and target; only if explicitly defined |
| Session | RequestResync | last confirmed server sequence and known snapshot version |

Conditional placeholders: ChangeSquadStance, AssignWorker, CancelCardAction and InitiateCoreAction are taxonomy placeholders only. Do not implement/expose unless explicitly supported by approved GDD. This table does not authorize new mechanics.

## 3. Validation categories
Simulation validates applicable match phase, participation, entity existence/ownership/state, visibility/targetability, map connectivity, legal region/slot, resource/Will affordability and capacity, prerequisites/tier/time gates, cooldown/active limits/card conditions, queue availability, range/terrain/movement constraints and GDD-defined restrictions. Transport code must not duplicate gameplay rules.

## 4. Acknowledgement outcomes
- Accepted: validated and committed to authoritative simulation order.
- Rejected: validation failed; include stable safe reason code.
- Duplicate: idempotency key already processed; return original outcome.
- ResyncRequired: client context stale or incompatible; no mutation implied.

Pending may be a local UI state, never an authoritative acknowledgement.

## 5. Atomicity and retry
- Validation and reservation/mutation are atomic.
- Rejection never partially spends resources, consumes cooldown, creates entities or reserves slots.
- Same command ID retry never repeats effects.
- Reusing an ID with a different payload is invalid.
- Commands after match end cannot alter result.
- Reconnecting clients retry only commands with unknown outcomes, using original IDs.

## 6. Ordering
Host assigns monotonic serverSequence and target simulation tick. Same-tick ordering follows ADR-003, still open. Client sequence/timestamp never overrides host order. Match-end cutoff follows GDD v2.0 and its tie-break rules.

## 7. Stable reason-code examples
MATCH_NOT_ACTIVE, ENTITY_NOT_FOUND, NOT_OWNER, INVALID_TARGET, TARGET_NOT_VISIBLE, INSUFFICIENT_RESOURCE, PREREQUISITE_NOT_MET, COOLDOWN_ACTIVE, CAP_REACHED, SLOT_UNAVAILABLE, CONTENT_MISMATCH, STALE_CONTEXT. Client maps codes to localized text. Do not leak hidden opponent state through rejection detail.

## 8. Before implementation
Trace every command to GDD requirement IDs; define payloads and target variants; verify cancellation semantics; freeze tick assignment/order through ADR-003; select serialization; define deduplication retention consistent with reconnect/recovery.

**No command handler, DTO, endpoint or gameplay code is created by this document.**
