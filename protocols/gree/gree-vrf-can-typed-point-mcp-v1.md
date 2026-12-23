# Gree VRF CAN Typed-Point MCP Candidate Boundary V1

## Scope and Safety

This is a read-only contract for native observations from retained register
images. It defines no write, probe or request operation. Candidate status
describes this read contract. Physical qualification is recorded separately
in the [qualification card](gree-vrf-can-qualification-card-v1.md). The
[opaque-cell boundary](gree-vrf-can-opaque-cell-mcp-v1.md) continues to describe
the specialised state-cell projection.

## Managed Namespace

The logical contract identifier is `can.v1.read`. The candidate wraps reads
through the existing generic native namespace of the managed CAN driver,
`canbusreg`. The identifier names the record contract.
`can.v1.read` is no tool.
An MCP client reads these points with the generic Gateway MCP tools
`driver_members_list` and `driver_member_get`. The record shape, filters,
record limit and `truncated` flag on this page belong to the record contract.
The generic tools return member entries and member values in their own shapes.
They take no `member`, `unit`, `type` or `limit` argument.
[Gateway MCP namespace contract](https://github.com/Project-Helianthus/helianthus-gateway/blob/main/docs/architecture/mcp-namespaces.md)
[Gateway driver member tools](https://github.com/Project-Helianthus/helianthus-gateway/blob/main/mcp/driver_members.go)

Each member is scoped to an interface instance and has the local name
`point.<family>.<unit>.<type>.<coordinate>.<kind>`. The family is `data` or
`addressed_data`. The two families remain distinct even at equal unit, type
and coordinate. Device-class resolution updates evidence on the same member.
[Managed point member contract](gree-vrf-receive-provider.md#managed-driver-native-point-members)

### Listing and reading points

To list the points of an interface, use `driver_members_list`:

1. Call `driver_namespaces_list`, which takes no arguments. Take the
   interface's instance from the `instances` of the `canbusreg` entry, and take
   the `root` node ID.
2. Call `driver_members_list` with `namespace` set to `canbusreg`, that
   `instance`, `node` set to `root` and a `page_size`. For each entry of kind
   `node`, call it again with the entry's `node`. The points are the attribute
   entries whose `key.local` starts with `point.`.
3. While an answer carries `next`, send it as `page_token` together with the
   returned `cut`. A page can hold fewer entries than `page_size`, or none,
   while `next` is present.

To read one point, call `driver_member_get` with the `key` of its entry. The
`key` holds `namespace`, `instance`, `node` and `local`, where `local` is the
`point.<family>.<unit>.<type>.<coordinate>.<kind>` name. The result carries the
member's descriptor and value. Listing and reading issue no bus request.

### Thermal mapping point names

The following snake_case names identify the points selected by the
[thermal placement table](gree-vrf-can-dictionary.md#thermal-placement)
under the [CAN naming contract](https://github.com/Project-Helianthus/helianthus-docs-canbus/blob/main/architecture/naming-contract.md).
The managed read uses the local member key. The first five rows have
read-only correspondences in the [Gree VRF CAN thermal correspondence](https://github.com/Project-Helianthus/helianthus-docs-semantic/blob/main/api/v1/mappings/gree-vrf-can-thermal-v1.md#correspondences).
The separate [terminal-unit fault correspondence](https://github.com/Project-Helianthus/helianthus-docs-semantic/blob/main/api/v1/mappings/gree-vrf-can-thermal-v1.md#terminal-unit-fault)
uses `indoor_unit_fault` at `1e:00` bit 0 as the source for
`thermal.status.terminal_unit_fault` on the configured indoor unit. The distinct
system fault flags, mode and compressor observations remain outside this partial
mapping. The consuming semantic contract assigns semantic resources and their
relationships.

| Point name | Dictionary location | Member type | Member coordinate | Member kind |
| --- | --- | --- | --- | --- |
| `indoor_air_temperature` | `20:00` | `20` | `0000` | `byte` |
| `temperature_setpoint` | `73:00` | `73` | `0000` | `byte` |
| `relative_humidity` | `20:09` | `20` | `0009` | `byte` |
| `wired_remote_humidity` | `20:18` | `20` | `0018` | `byte` |
| `module_running_capacity` | `31:85` | `31` | `0085` | `byte` |
| `whole_unit_mode` | `21:51` | `21` | `0051` | `byte` |
| `indoor_unit_fault` | `1e:00` bit 0 | `1e` | `0000` | `bit` |
| `system_fault_with_shutdown` | `1e:0a` bit 1 | `1e` | `0051` | `bit` |
| `system_fault_without_shutdown` | `1e:0a` bit 2 | `1e` | `0052` | `bit` |
| `system_fault_unrecoverable` | `1d:0e` bit 3 | `1d` | `0073` | `bit` |
| `system_fault_recoverable` | `1d:0e` bit 4 | `1d` | `0074` | `bit` |
| `system_compressors_running` | `1f:0a` bit 1 | `1f` | `0051` | `bit` |

`DevGroupMode` at `21:51` reports whole-unit mode. `IDUMode` at `21:00`
reports indoor-unit mode. The `byte` kind uses the starting byte coordinate
for both one-byte and two-byte values. `module_running_capacity` describes
the running capacity of the reporting module in per mille. Its target
capacity is a separate observation at `31:87`.

`indoor_unit_fault` reads `IDUTotalSta` alone. A set bit means `Error` and a
clear bit means `Normal`. It describes the reporting indoor unit. The system
fault rows have their own coordinates and meanings.

Unlisted points are addressed by type and coordinate within the same
interface, family, unit and kind scope. Their dictionary label, when present,
is noncanonical text. An unlisted coordinate without a typed dictionary
entry acquires no typed member from this rule.

## Point Evidence

The generic read takes a key with `namespace` (`canbusreg`), `instance`,
`node`, and `local`. The candidate exposes that managed interface instance
as `interface_instance` and the local name as `member`. The node scopes the
managed read to the native device node. The local name carries the family,
unit, type, coordinate and kind. The unit in the name is the native register
address. Addressed data uses a destination address. For data, the address
identifies where the register is kept and the sender remains unresolved. A
byte member uses a byte coordinate and a container uses its dictionary byte
index. A bit member uses the absolute register bit coordinate `C`.

The [register model](gree-vrf-can-register-model.md#register-coordinates-and-frame-rules)
locates bit `C` in dictionary container `C / 8` (integer division), at
dictionary bit `C % 8`. In a covering frame starting at `S`, its offset
is `C - S`. The value byte is `(C - S) / 8` using integer division, counted
from the first byte after the start coordinate. The bit in that value byte
is `(C - S) % 8`, least significant bit first. The dictionary position
follows the register coordinate. The payload position follows the frame
start.

The generic read returns a descriptor and a value that refer to the same
native member. The driver registers a read member with instance scope and
schema `canbusreg.native.point`. The descriptor identifies the namespace,
instance and local name, and its state can carry a lifecycle generation.
The [managed driver source](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/main/driver/can_factory_namespace.go)
defines the baseline encoded body below.

| JSON field | Evidence | Representation |
| --- | --- | --- |
| `device_class` | Native device identity evidence | Always a string: `outdoor`, `indoor`, `hot_water`, `water_tank`, or `unknown`. |
| `raw` | Native observation | Always an array of byte integers supplied by the point, possibly empty. The register model represents a bit read as `00` or `01`. |
| `value` | Decoded native value | Optional decoded number as a string, either a decimal integer or a `numerator/denominator` ratio. |
| `unit` | Dictionary annotation | Dictionary unit string, omitted when empty. Presentation conversion uses a separate member. |
| `enumeration` | Dictionary annotation | Always a string. Empty when there is no label. |
| `received_at` | Receipt metadata | Receipt time as a decimal string in monotonic nanoseconds, omitted when zero. |
| `label_only` | Dictionary annotation | Always a boolean carrying the dictionary marker. |
| `conflict` | Dictionary annotation | Dictionary conflict text, omitted when empty. |
| `validity` | Observation status | First applicable value: `absent` for a point marked not present, `conflict`, `label_only`, `invalid` for an unavailable decode or zero denominator, otherwise `good`. A fenced read returns `stale` in place of any of these except `absent`. |

The [additive registry contract](gree-vrf-receive-provider.md#additional-native-point-fields)
requires four nullable top-level properties on that same managed body.
The baseline body omits these properties. Under the candidate `can.v1.read`
contract, the wrapper would project those four registry properties into the
outer record, use the key and descriptor for `interface_instance` and
`member`, and keep all other managed properties and their existing omission
rules in `body`. Register decoding, dictionary selection and observation
generation remain registry responsibilities.

| JSON field | Candidate representation and source |
| --- | --- |
| `interface_instance` | Interface instance string from the managed key and descriptor. |
| `member` | Local managed point member name from the managed key and descriptor. |
| `device_identifier` | Registry `device_identifier` from complete `10:04` evidence for the observation's interface, family, unit and receive lifetime. String with `0x` and four lowercase hexadecimal digits, or `null`. |
| `native_label` | Registry `native_label` for the dictionary entry or selected bit, or `null`. `body.enumeration` remains the label for the observed value. |
| `value_type` | Registry `value_type` from the applicable dictionary entry, including `bits` for a bit member, or `null`. |
| `receive_generation` | Registry `receive_generation` of the retained observation as a decimal integer string, or `null`. |

The baseline family-separation test shows late identity updating
`device_class` on both family members while keeping their keys distinct.
That class update establishes no same-family identifier association for the
other member. The registry can supply a complete, applicable identifier even
when its class is `unknown`. These fields describe the native unit and its
observation. Configured equipment and semantic resources have separate
identities.

The Linux virtual CAN replay checks that each current point descriptor's
generation agrees with the current receive counter in its receive lifetime.
Around stop and restart, a retained value, if available, is stale and keeps
its earlier receipt. Descriptor agreement for current points establishes no
observation generation for a retained value. The replay checks the generic
member read and zero gateway transmissions on the simulated bus. It predates
the four-field registry contract and the candidate wrapper.

- The tree at the 2026-12-14 23:49:13 UTC merge contains the member
  registration and body in `driver/can_factory_namespace.go`, class
  resolution in `driver/can_factory_gree_instance.go`, and the two-family
  test in `driver/can_factory_gree_member_test.go`.
  [CAN registry PR #306](https://github.com/Project-Helianthus/helianthus-canbusreg/pull/306)
- The 2026-12-14 21:10:05 UTC merge contains `TestGatewayGreeVcan` in
  `acceptance/twohost/can/gateway_gree_linux_test.go`.
  [Semantic documentation PR #462](https://github.com/Project-Helianthus/helianthus-docs-semantic/pull/462)

## Missing and Ambiguous Values

- **Absent.** With no complete observation of the required width, there is
  no observation to publish and no zero, default or estimate. The namespace
  returns a missing-member error for an unregistered member. The
  `absent` validity token describes a supplied point marked not present.
  A partial update outside
  a point's span leaves that point intact. For a multi-byte point, a narrower
  overlapping update leaves the last complete value and its receipt intact.
  Bytes from different frames, image keys or receive generations are never
  combined to complete the value.
- **Unknown enumeration.** Keep the decoded number in `value` and return
  an empty `enumeration`. Unknown class leaves class-dependent
  interpretation unresolved.
- **Raw only.** A published point without a decode carries the supplied raw
  bytes and metadata and omits `value`. A raw frame alone establishes no
  typed member for an unlisted coordinate.
- **`label_only`.** The body carries the marker and any raw bytes supplied
  by the point. The marker establishes no unit, enumeration or effect.
- **`conflict`.** The body carries the conflict text and any supplied raw
  bytes. It retains a mechanical decode when available, with the disputed
  interpretation still unresolved.

## Bounds and Ordering

The [register model](gree-vrf-can-register-model.md#register-coordinates-and-frame-rules)
defines the complete-width read and its [synthetic vectors](gree-vrf-can-register-model-vectors.json)
exercise a coordinate space of `0x00..0xff` for bytes or bits. The member
identity has two families, unit and type each in `0x00..0x7f`, and three
kinds. An exact interface and member key selects zero or one body. The
receive provider bounds retained images per interface.

The candidate accepts optional exact `interface_instance` and `member`
filters. A `member` filter requires `interface_instance`. It also accepts
optional exact `unit` and `type` filters for the native address and register
type segments of the local member name. Each uses the member's two lowercase
hexadecimal digits, `00` through `7f`, without `0x`. For example, `unit: "20"`
selects native address `0x20`. A measurement unit such as `℃` belongs to
`body.unit`. Omitted filters add no restriction. An optional integer `limit`
defaults to 256 and accepts values from 1 through 256 inclusive. Invalid
filters, filter combinations and limits are argument errors.

Require every supplied filter to match a registered point member. Then sort
by ascending interface instance and local member name in bytewise lexical
order. The fixed-width hexadecimal segments put unit, type and coordinate in numeric
order within each preceding segment. Apply the limit after sorting,
independently of binding or publication order.

The result contains `records` and a boolean `truncated`. Return at most
`limit` whole records and set `truncated` to true exactly when additional
matching records were omitted. An empty selection returns an empty array
with `truncated: false`. An exact lookup of an unregistered member keeps
the managed missing-member error. A registered exact member excluded by
`unit` or `type` produces an empty selection. Each record preserves its
complete available native value, following the [opaque-cell evidence boundary](vrf-canbus.md#bounded-opaque-cell-projection).
A record limit never trims raw bytes or replaces evidence with a summary.

## Synthetic Example

The unaligned [register vector](gree-vrf-can-register-model-vectors.json)
starts with frame bytes `13 01 80`. For `C = S = 0x13`, the dictionary
position is container `0x02`, bit 3. The frame offset is zero, so the read
uses bit 0 of the first value byte `0x01` and returns raw `01`. The next
frame starts at `0x14`. The vector retains the value at `0x13` from the
first frame and reads `0x14` from the second. The addressed-data
member for the first bit is `point.addressed_data.20.1f.0013.bit`.

For the candidate request below, the table lists synthetic registered
members in discovery order.

```json
{"interface_instance": "example", "unit": "20", "type": "20", "limit": 1}
```

| Interface instance | Local member | Selection |
| --- | --- | --- |
| `example` | `point.data.20.20.0009.byte` | Matches |
| `example` | `point.data.20.1e.0000.bit` | Different type |
| `another` | `point.data.20.20.0000.byte` | Different instance |
| `example` | `point.addressed_data.21.20.0000.byte` | Different unit |
| `example` | `point.data.20.20.0000.byte` | Matches |

The two matches sort with coordinate `0000` first. The limit omits `0009`,
so `truncated` is true. The returned `IndoorEnvTemp` has a one-millisecond
receipt and an established receive generation. Its device identifier is
unavailable.

```json
{
  "records": [
    {
      "interface_instance": "example",
      "member": "point.data.20.20.0000.byte",
      "device_identifier": null,
      "native_label": "IndoorEnvTemp",
      "value_type": "uint8Minus100",
      "receive_generation": "1",
      "body": {
        "device_class": "unknown",
        "raw": [122],
        "value": "22",
        "unit": "℃",
        "enumeration": "",
        "received_at": "1000000",
        "label_only": false,
        "validity": "good"
      }
    }
  ],
  "truncated": true
}
```
