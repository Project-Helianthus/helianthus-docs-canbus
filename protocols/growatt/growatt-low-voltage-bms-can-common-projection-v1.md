# Growatt Low-Voltage BMS CAN Common Projection V1

## Scope and Safety

This contract defines a caller-selected projection for fields
that are shared by the documented Growatt low-voltage BMS CAN V1.04 and V1.08
layouts. It is an implementation-neutral projection boundary, not a revision
profile, decoder admission rule, equipment match, electrical claim, or control
contract.

The caller explicitly selects this common projection for one source interface.
That selection does not identify a connected BMS, select V1.04, V1.07, or
V1.08, or establish a firmware-to-protocol-revision relation. The documents
provide no published firmware-to-protocol-revision correlation; firmware MUST
NOT select a revision.

Support is declared from the protocol documents. Frames the specification
documents as commands have a transmit path. The transport offers the
publication API and canbusreg decides what is sent. This contract does not
establish a physical result, equipment health, or installed-product
compatibility.

## Input Boundary

An eligible observation is a standard 11-bit, non-RTR data frame with DLC 8.
The caller keeps each interface and source isolated: no raw frame, field, or
state from one interface or source can complete, replace, or conflict-resolve
data for another. A frame with another identifier form, RTR state, or DLC is
raw evidence only.

The projection retains every eligible and ineligible input as available raw
evidence with interface identity, source identity when available, listener
sequence, monotonic observation time, identifier, extended-identifier state,
RTR state, effective payload length, raw DLC, and all data bytes. A provider
that lacks an item leaves it unavailable and MUST NOT fabricate it. Unknown
identifiers, malformed frames, and fields not listed below remain raw.

## Common Field Projection

The following common fields are available when their individual frame geometry
is valid. Unknown revision and revision conflict do not suppress these shared
fields. They suppress only fields whose documented layouts diverge.

| ID | Shared projection | Withheld divergent content | Evidence |
| --- | --- | --- | --- |
| `0x311` | Charge-voltage, charge-current, and discharge-current limits, each as big-endian `u16` in the existing 0.1 V or 0.1 A units. | Status remains raw: V1.04 defines status bits 10--11, while V1.08 reserves those bits. | [V1.04 Rev_04 p. 4](https://www.amosplanet.org/wp-content/uploads/2022/04/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1.04-1.pdf#page=4); [V1.08 p. 5](https://www.scribd.com/document/541900756/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1-08#page=5) |
| `0x312` | Raw protection bytes 0--1, raw warning bytes 2--3, and pack count at byte 4. | Bytes 5--7: V1.04 defines manufacturer bytes and total-cell count; V1.08 defines a derating reason and reserved bytes. | [V1.04 Rev_04 p. 5](https://www.amosplanet.org/wp-content/uploads/2022/04/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1.04-1.pdf#page=5); [V1.08 p. 8](https://www.scribd.com/document/541900756/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1-08#page=8) |
| `0x313` | Pack voltage, pack current, SOC, and SOH. | Bytes 4--5: V1.04 defines maximum-cell temperature; V1.08 defines average temperature. | [V1.04 Rev_04 p. 6](https://www.amosplanet.org/wp-content/uploads/2022/04/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1.04-1.pdf#page=6); [V1.08 p. 10](https://www.scribd.com/document/541900756/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1-08#page=10) |

Multi-byte shared values are big-endian. A named status, protection, warning,
or reserved bit is not inferred from the raw bytes unless a separately selected
revision contract defines it. A set raw protection or warning bit is an
observation, not a health conclusion.

## Revision and Conflict Handling

The projection does not inspect firmware or construct a revision from frames.
When an external caller supplies an unknown, absent, or conflicting revision
label, valid shared fields remain available and every divergent field is
withheld. The same rule applies when later revision-specific evidence conflicts
with the layouts listed here. No fallback selects V1.04, V1.07, or V1.08.

Selecting `growatt.bms.low_voltage.can.v1_04` remains a separate operation
under the [V1.04 contract](low-voltage-bms-can-v104.md). This common projection
does not alter that contract's admission, decoded fields, raw evidence, or
`RawStatus` behavior.

## Topology Context Values

The project-code [PCS protocol](growatt-low-voltage-bms-can-pcs-protocol-v1.md)
and [LINK protocol](growatt-low-voltage-bms-can-link-protocol-v1.md) bind each
decoded value to a caller-selected topology context. The following table lists
every allowed value of each context member and states whether the member is
asserted by configuration or observed on the wire. It does not change this
projection's admission, its shared fields, or any frame layout.

| Member | Allowed values | Asserted or observed | Rule |
| --- | --- | --- | --- |
| `bank` | `ordinary`, `parallel` | Asserted by configuration | `ordinary` is the documented standard bank; `parallel` is the documented parallel bank. The frame carries no bank selector, so traffic and decoded plausibility never select the bank. |
| `scope` | `local`, `aggregate` | Asserted by configuration | `local` is the reporting controller's own measurement scope. `aggregate` is a stack, gateway, or parallel-group summary. No frame carries a scope selector. |
| `endpoint` | PCS: `coordinator`, `participant`, `gateway`. LINK: the runtime source address `SS` as two uppercase hexadecimal digits, except `FF` | PCS: asserted by configuration. LINK: observed on the wire | Standard PCS identifiers carry no sender address. A LINK frame whose source address differs from the asserted endpoint does not bind to it. |
| `group` | `0` to `7`, or absent | Observed on the wire | Parallel addressed families carry the group address as the identifier low nibble `X`; `333` carries a group in B0. The member is absent when the selected frame family carries no group. |
| `slot` | `0` to `255`, or absent | Observed on the wire | The frame's own slot byte, such as `326.B0`, `327.B0`, `333.B1`, `51X.B0` or `52X.B0`. The member is absent when the selected frame family carries no slot. |

A value outside this table is not admitted: the frame remains raw evidence and
every context-dependent interpretation is withheld. An observed member confirms
or conflicts with the caller's selection; it never changes it, and a conflict
withholds the dependent interpretation.

The PCS flavor and the bank are asserted together. Standard PCS pairs with the
`ordinary` bank and parallel PCS pairs with the `parallel` bank; any other
pairing is a context conflict that withholds every bank-dependent field, such
as the `326` current offset. Release-11 slot reports `326`, `327` and `333`
exist for the standard PCS and for the selected parallel profile.

## Pack and Battery Membership

This section states which identifiers the documented Growatt profiles carry
for a pack, a battery, or a system, how long each one holds, and on which
grounds packs can be grouped. It changes no admission rule, field, or frame
layout, and it defines no relation for a consumer model.

No cited definition gives a battery or a system a persistent identifier of its
own. The profiles carry serials, slots, addresses, and counts. Which
packs form one battery is therefore Unknown from native evidence in every
profile below. The strongest native ground is narrower: one attributed
reporter names a pack, or in V1.08 a battery ID, in its own report.

Every statement about membership has one of three sources, and a consumer
keeps them apart:

| Source | Meaning |
| --- | --- |
| Native | A frame carries the value, and the cited definition says what it names. |
| Configured | An operator states it explicitly. It stays the operator's statement and never becomes native evidence. |
| Unknown | Neither of the above exists. Unknown means neither "one battery" nor "separate batteries". |

The grade Proven means that the cited definition states the row. Unknown means
that it does not, and the row names the missing fact. Grades concern the
documents, not a hardware test. The following are never grounds for grouping:
a count, equal CAN identifiers or addresses, frames seen on one bus or close
in time, similar measurements, or a shared project code, release, manufacturer
code, or version.

The V1.04 and V1.08 rows rest on the published revision documents, and each
applies only to an endpoint configured with that revision. The PCS, LINK, and
monitor rows rest on the contract pages of this repository, which cite no
public source, and each applies only to an endpoint configured with that
profile. V1.04 and V1.08 identifiers have the `0x` prefix. The others are
hexadecimal without it, as on their own pages.

### Identifiers by Profile

| Profile | Identifier | What it names | Stability | Definition |
| --- | --- | --- | --- | --- |
| V1.04 | `0x319` byte 7, protected-pack ID | The address of the pack with a reported fault. The revision history adds it for batteries in parallel. | An address in one report. The document gives no assignment rule and no lifetime. | [Rev_04 p. 2](https://www.amosplanet.org/wp-content/uploads/2022/04/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1.04-1.pdf#page=2), [p. 6](https://www.amosplanet.org/wp-content/uploads/2022/04/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1.04-1.pdf#page=6) |
| V1.04 | `0x321` byte 2, programming-pack ID | The address of the pack being updated. | Meaningful only for that update report. | [Rev_04 p. 8](https://www.amosplanet.org/wp-content/uploads/2022/04/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1.04-1.pdf#page=8) |
| V1.04 | Battery or system identifier, pack serial | None exists. `0x320` carries a manufacturer code, versions, and a build time. | Not applicable. | [Rev_04 p. 7](https://www.amosplanet.org/wp-content/uploads/2022/04/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1.04-1.pdf#page=7) |
| V1.08 | Battery ID in `0x212` byte 1, `0x324` frame 0 byte 1, and `0x325` byte 1 | The battery that a query addresses and a response describes. | An address. The document gives no range, assignment rule, or lifetime. | [V1.08 sections 2 and 4](https://www.scribd.com/document/541900756/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1-08); [`0x212` exchange](low-voltage-bms-can-v108.md#0x212-request-and-response) |
| V1.08 | `0x324` serial, 16 bytes, up to 32 | The serial of the battery with the ID in frame 0. Later frames carry no ID. | The only V1.08 device identifier that is not an address. It is a battery serial: no statement maps the battery ID to a pack or to the protected-pack ID in `0x319`. The document states neither uniqueness nor permanence. It is sent only in answer to `0x212`. | [V1.08 section 4](https://www.scribd.com/document/541900756/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1-08); [V1.08 frame map](low-voltage-bms-can-v108.md#frame-map) |
| V1.08 | `0x319` byte 7, protected-pack ID | The address of the pack with a reported fault. No statement says that it uses the battery IDs of `0x212`. | An address in one report. | [V1.08 section 3](https://www.scribd.com/document/541900756/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1-08); [V1.08 frame map](low-voltage-bms-can-v108.md#frame-map) |
| Addressed monitor | BCU and BMU parts of the identifier | Protocol addresses: BCU for system data, BMU with BCU for module data. | Addresses. The page gives no lifetime. It does not list which base identifiers are system data and which are module data. | [Addressed monitor profile](growatt-low-voltage-bms-can-monitor-addressed-profile-v1.md#addressed-monitor-profile) |
| Addressed monitor | `04120000` B4--B7, numeric serial | A BMS serial number. Its byte order is open, so only the raw bytes are kept. | Not stated. No link to the serials in the records below is stated. | [Version and numeric serial](growatt-low-voltage-bms-can-monitor-addressed-profile-v1.md#04120000--version-and-numeric-serial) |
| Addressed monitor | BMS serial number and barcode in the `188E0000` and `18810000` records | `188E0000` describes a module. For `18810000` the page names a product and does not say whether that is a module or a system. | Not stated. The page defines no request for either record. | [Module information](growatt-low-voltage-bms-can-monitor-addressed-profile-v1.md#188e0000--module-information), [product information](growatt-low-voltage-bms-can-monitor-addressed-profile-v1.md#18810000--product-information) |
| Standard PCS | `324` serial, 16 bytes, with the module or slot in fragment 0 | The device that the endpoint reports in that slot. A master can publish the cached serial of a slave. `QAaT8252`, `QAAA0002`, and the gateway upstream send only zeros here. | Holds for one bus, endpoint, and identity epoch. Uniqueness and permanence are not stated. | [Serial fragments](growatt-low-voltage-bms-can-pcs-protocol-v1.md#324-325-serial-fragments-and-placeholder) |
| Standard PCS | Slot in `317` (SOH/slot form), `326`, `327`, `333`; module in `329` | A position in the report of the endpoint. The identifier carries no sender address. | A position, reusable. `326`, `327`, and `333` are defined only for the release-11 contract. | [Slot extensions](growatt-low-voltage-bms-can-pcs-protocol-v1.md#326-327-329-333-334-optional-slot-extensions) |
| Parallel PCS | Group address `X`, the identifier low nibble; group in `333` B0 | A publisher in the parallel group. It is neither a module slot nor a LINK address. | An assigned address, normally below 8. | [Parallel profile](growatt-low-voltage-bms-can-pcs-protocol-v1.md#standard-parallel--clustering-profile) |
| Parallel PCS | `6CX` serial, 16 bytes, with the module in the B0 high nibble | The module that group address `X` reports. | Holds for one bus, group, module, and identity epoch. Uniqueness and permanence are not stated. | [Addressed families](growatt-low-voltage-bms-can-pcs-protocol-v1.md#addressed-families-50x68x-6cx-6dx) |
| Extended PCS | Source address `SS`; `1910FFF4` B7 | A stack endpoint, not a pack. | A runtime address. | [Extended PCS 19xx](growatt-low-voltage-bms-can-pcs-protocol-v1.md#extended-pcs-19xx) |
| Extended PCS gateway | `1918F5F2` serial | The gateway itself. It lists no serial beneath the gateway. | The gateway takes serial fragments into local state, so permanence is not established. | [Local gateway serial service](growatt-low-voltage-bms-can-pcs-protocol-v1.md#1918-1919-local-gateway-serial-service) |
| LINK | Source address `SS` on the `18xxF4SS` route | The module that sends the frame. | A runtime address. Discovery can change it. | [LINK addressing](growatt-low-voltage-bms-can-link-protocol-v1.md#transport-addressing-and-data-validity), [coordinator traffic](growatt-low-voltage-bms-can-link-protocol-v1.md#coordinator-and-stack-traffic) |
| LINK | `18FBF4SS` serial, groups L1--L8 | The module at source `SS`. Group L0 has no periodic serial. | Holds for one source and session. Uniqueness is not stated, and received `188C` fragments can overwrite the identity assembly. | [Serial announcements](growatt-low-voltage-bms-can-link-protocol-v1.md#serial-number-and-date-announcements), [service families](growatt-low-voltage-bms-can-link-protocol-v1.md#other-service-and-coordination-families) |

The PCS family in `321`, the PCS version words, the gateway release in
`191DDFF2`, and the LINK `1802` token name a project code or release. Many
devices can share them, so they identify no pack. V1.05 and V1.07 have no
complete layout, so their identifiers are Unknown.

### Grounds for Grouping by Profile

| Profile and scope | What native evidence establishes | What stays Unknown, and the missing fact |
| --- | --- | --- |
| V1.04 | Proven: a pack is a battery group with its own BMS ([p. 3](https://www.amosplanet.org/wp-content/uploads/2022/04/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1.04-1.pdf#page=3)). In parallel, cell numbers run from the main battery through each slave in turn, and the voltage extrema cover all of their cells ([p. 7](https://www.amosplanet.org/wp-content/uploads/2022/04/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1.04-1.pdf#page=7)). A pack ID in `0x319` or `0x321` thus names an address in the parallel connection that the report describes. | The packs of that connection and which battery it is. `0x312` byte 4 counts batteries in parallel ([p. 5](https://www.amosplanet.org/wp-content/uploads/2022/04/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1.04-1.pdf#page=5)) and lists none. A pack without a reported fault or update is never named. The document defines pack and cell, but neither battery nor system. |
| V1.08 | Proven: the same pack definition and cell numbering ([V1.08 sections 1 and 3](https://www.scribd.com/document/541900756/Growatt-BMS-CAN-Bus-protocol-low-voltage-V1-08)). A complete `0x324` response binds one serial to one battery ID. | Whether a battery ID names one pack, and which protected-pack ID in `0x319`, if any, belongs to it. Whether two battery IDs that answer on one bus belong to one parallel connection. No field states either, and the standard identifiers carry no sender address. |
| Common projection | Nothing. It projects the `0x312` count and no pack ID or serial. | Every pack identity and every grouping. |
| Addressed monitor | Proven: a module-data identifier pairs one BMU with one BCU. This is an address pair. | Whether the BMUs under one BCU are the packs of one battery. The page does not define a BCU as a battery, and no record names its parent. |
| Standard PCS, `ordinary` bank, `local` scope | Proven: a complete `324` sequence binds one serial to one slot of the reporting endpoint. Several slots can be grouped only as "slots reported by this endpoint". | Whether these slots are one stack or one battery, and whether the list is complete. A partial serial cycle is no inventory. |
| Standard PCS, `ordinary` bank, `aggregate` scope | Proven: a value describes a stack, gateway, or parallel-group summary. The slot in an aggregate `317` can rotate. | Which packs contributed. Counts such as `312.B4` do not name them, and an aggregate value belongs to no single pack. |
| Parallel PCS, `parallel` bank, `local` scope | Proven: `6CX` binds one serial to one module under one group address. Modules can be grouped only as "modules reported under group `X`". | Whether one group address is one battery, and whether two group addresses belong to the same one. |
| Parallel PCS, `parallel` bank, `aggregate` scope | Proven: `590`, `690`, `6A0`, `6B0`, and `6E0` are coordinator summaries. | Which groups and modules contributed. No field of these summaries is assigned to a serial, group, or module. |
| Extended PCS and gateway | Proven: a gateway aggregates selected stacks, and upstream `330` gives the addresses of the stacks that hold the extrema. | The packs in each stack. Upstream `324` is zero, and `312.B4` is a sum of reported counts. |
| LINK, module sources | Proven: a complete `18FB` sequence binds one serial to one source in one session. LINK is defined as communication within a stack ([PCS scope](growatt-low-voltage-bms-can-pcs-protocol-v1.md#scope-and-conventions)). | Which stack the sources belong to and which modules the coordinator accepted. The route names the coordinator role `F4`, not a particular coordinator, and no frame lists members by serial. |
| LINK, coordinator aggregate | Proven: `180D`, `180E`, and `180F` from `F4` are aggregate output, and `180F` B4 is a module count. | Which sources were aggregated. An equal number of observed sources does not answer it. |

Serial binding needs a complete, conflict-free sequence under the rules of its
own page. A partial serial names nothing. Order and conflicts are judged within
one reassembly context, not across the whole bus:

- LINK `18FB` sequences are separate for each bus, source, and session.
- Parallel PCS `6CX` sequences are separate for each bus, group address,
  module, and identity epoch.
- Standard PCS `324` and V1.08 `0x324` carry the slot or battery ID only in the
  first fragment. Later fragments cannot be assigned to one of two mixed
  sequences, so an interleaved sequence names nothing.

Fragments of two LINK sources, or of two `6CX` keys, that alternate on the bus
therefore do not invalidate each other. No page states that
equal serials from two interfaces, or from a PCS and a LINK view, prove one
physical pack. The LINK page states that a serial fragment or an address is
not sufficient to merge two physical bus sources
([interoperability rules](growatt-low-voltage-bms-can-link-protocol-v1.md#interoperability-rules)).

### Distinguishing Cases

All cases are synthetic. "Serial A" and "serial B" stand for two different
complete serials.

| Case | Native evidence | What stays Unknown | What explicit configuration can add |
| --- | --- | --- | --- |
| Two interfaces, both V1.08. Battery ID 1 answers with serial A on one and serial B on the other. | Two battery serial reports with different serials. The equal ID joins nothing. | Whether either battery ID names one pack, how many packs exist, and whether the two reports concern one installed battery. | The operator can state which battery each interface serves. This gives no pack count and no link to a pack ID in `0x319`. |
| Two V1.08 interfaces report the same battery ID and the same serial A. | Two reports of one serial value. | Whether this is one device seen twice, a repeated report, or a duplicate serial. | The operator can state that both views show one device. The two native reports stay separate. |
| Two transmitters on one V1.04 or standard PCS interface. `0x312` alternates between two counts. | Raw frames only. The identifiers carry no sender address, so the stream is ambiguous. | Which transmitter sent which frame, and so every per-device value. | Nothing for these frames. Configuration cannot recover a sender that the frame does not carry. A separate interface for each device can. |
| A LINK source changes its module: source `03` announces serial A and later serial B. | Within one session, one binding, to serial A, and then a conflict. The conflict makes source `03` [Ambiguous](growatt-low-voltage-bms-can-link-protocol-v1.md#release-11-field-and-behavior-gates) and invalidates reassembly and freshness state that depends on serial A. Serial B is not bound. It can be bound only after a new association or session, by a complete sequence received there. | While source `03` is Ambiguous, which module sends its further data: it belongs to neither serial. In every case, whether serial A left, was readdressed, or is silent. Values of serial A do not pass to serial B. | A statement about serial A does not pass to serial B. A statement about source `03` alone cannot tell them apart. If source `03` reports serial A again in a new session, the earlier statement does not cover that report either. |
| A LINK module changes its source: serial A at `03`, later at `05`. | The same serial value under two addresses, one after the other. | Whether it is the same physical module, because uniqueness and permanence are not stated. | A statement about serial A at source `03` covers only that source and session. The report at `05` stays without a battery until the operator states its membership too. One statement can name both sources, each with its session. |
| Bank collision: `326` slot 1 is received in the `ordinary` and in the `parallel` bank. | Identical identifier and slot byte. No frame carries a bank selector. | Whether the two slots are the same pack. The slot number does not decide it. | The configured bank keeps the two contexts apart. It states neither that the packs differ nor that they share a battery. |
| Group collision: `6C1` and `6C2` both report module 1. | Two keys, because the group address differs. | Whether both groups are parts of one battery. | The operator can state it for each group on that interface. |
| Aggregate count: LINK `180F` B4 is 4, and four module sources are seen. | A count from `F4` and four separate sources. | Whether the four sources are the four counted modules. | The operator can list the modules. The count then agrees or disagrees with the list, but proves nothing. |
| Cached serial: a master publishes `324` with slot 2 and serial A. | The endpoint reports serial A in slot 2. The sender need not be that pack. | The physical origin, the age of the cached copy, and the battery. | The operator can state the battery of serial A in slot 2 of this endpoint for one identity epoch. This does not refresh the cached copy. |
| Gateway view: upstream `312.B4` is 8, and `324` is zero. | A sum over the selected stacks. No pack is visible. | All pack identities and their division among stacks. | The operator can describe the installation, but no native pack data results from it. |

### Explicit Configuration

No member of the [topology context](#topology-context-values) names a battery,
stack, or system. `bank`, `scope`, `endpoint`, `group`, and `slot` select how a
frame is read. Two configured instances with equal values, or on one
interface, are not thereby parts of one battery, and a set of configured
instances is not one battery by default.

Membership in a named battery therefore needs a separate, explicit operator
statement. This page defines no format for it. Such a statement:

- names its subject exactly: a configured instance on one interface, or a
  reported device by its complete serial or by its slot, in one named reporting
  context. That context includes the session for LINK, with the interface and
  source address, and the identity epoch for PCS;
- covers only the reporting contexts that it names. The same serial from
  another interface, endpoint, group, slot, or source address, or in a new
  session or identity epoch, is not covered until a statement names that
  context, because uniqueness and permanence of serials are not stated;
- ends for every reported device, whether named by serial, address, or slot,
  when its session or identity epoch ends or its association changes. A
  replacement module can reuse both the address and the serial, so equal values
  do not carry the statement over. If it is not known whether the association
  continued, membership is Unknown until the operator states it again. This
  also holds for V1.08, which defines no lifetime for a battery ID or serial;
- supplies no missing serial, slot, count, or measurement;
- leaves contradicting native evidence visible as a conflict, and neither side
  replaces the other.

Without a native ground or an operator statement, membership stays Unknown.

## Non-Claims

V1.07 has only revision-note evidence in the linked version record and does
not supply a complete field layout here. Sigineer material is a distinct family
and supplies neither Growatt fields nor revision selection. This contract does
not define a command, polling behavior, active balancing, or a capability to
control equipment.
