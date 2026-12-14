# Gree VRF CAN Typed-Point MCP Candidate Boundary V1

## Scope and Safety

This is a read-only contract for native observations from retained register
images. It defines no write, probe or request operation. Candidate status
describes this read contract. Physical qualification is recorded separately
in the [qualification card](gree-vrf-can-qualification-card-v1.md). The
[opaque-cell boundary](gree-vrf-can-opaque-cell-mcp-v1.md) continues to describe
the specialised state-cell projection.

## Managed Namespace

The candidate MCP method is `can.v1.read`. It reads points through the
existing generic native namespace of the managed CAN driver. The
[managed point member contract](gree-vrf-receive-provider.md#managed-driver-native-point-members)
defines the interface instance scope and the member name
`point.<family>.<unit>.<type>.<coordinate>.<kind>`. The family is `data` or
`addressed_data`. The two families remain distinct even at equal unit, type
and coordinate. Device-class resolution updates evidence on the same member.

### Thermal mapping point names

The following snake_case names identify the points selected by the
[thermal placement table](gree-vrf-can-dictionary.md#thermal-placement)
under the [CAN naming contract](https://github.com/Project-Helianthus/helianthus-docs-canbus/blob/main/architecture/naming-contract.md).
The managed read uses the local member key. The first five rows have
read-only correspondences in the [Gree VRF CAN thermal correspondence](https://github.com/Project-Helianthus/helianthus-docs-semantic/blob/main/api/v1/mappings/gree-vrf-can-thermal-v1.md#correspondences).
The mode, fault and compressor rows record native names outside that partial
mapping. The consuming semantic contract assigns semantic resources and
their relationships.

| Point name | Dictionary location | Member type | Member coordinate | Member kind |
| --- | --- | --- | --- | --- |
| `indoor_air_temperature` | `20:00` | `20` | `0000` | `byte` |
| `temperature_setpoint` | `73:00` | `73` | `0000` | `byte` |
| `relative_humidity` | `20:09` | `20` | `0009` | `byte` |
| `wired_remote_humidity` | `20:18` | `20` | `0018` | `byte` |
| `module_running_capacity` | `31:85` | `31` | `0085` | `byte` |
| `whole_unit_mode` | `21:51` | `21` | `0051` | `byte` |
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

Unlisted points are addressed by type and coordinate within the same
interface, family, unit and kind scope. Their dictionary label, when present,
is noncanonical text. An unlisted coordinate without a typed dictionary
entry acquires no typed member from this rule.

## Point Evidence

The interface instance, family, unit, type, coordinate and kind form the
native member key outside the body. The unit in the name is the native
register address. Addressed data uses a destination address. For data, the
address identifies where the register is kept and the sender remains
unresolved. A byte member uses a byte coordinate and a container uses its
dictionary byte index. A bit member uses the absolute register bit
coordinate `C`.

The [register model](gree-vrf-can-register-model.md#register-coordinates-and-frame-rules)
locates bit `C` in dictionary container `C / 8` (integer division), at
dictionary bit `C % 8`. In a covering frame starting at `S`, its offset
is `C - S`. The value byte is `(C - S) / 8` using integer division, counted
from the first byte after the start coordinate. The bit in that value byte
is `(C - S) % 8`, least significant bit first. The dictionary position
follows the register coordinate. The payload position follows the frame
start.

The [managed driver source](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/main/driver/can_factory_namespace.go)
defines the `canbusreg.native.point` body.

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

Each candidate read record contains the managed `body` above and these
record fields. A `null` field denotes unavailable evidence.

| JSON field | Representation |
| --- | --- |
| `interface_instance` | Interface instance string from the managed namespace. |
| `member` | Local managed point member name. |
| `device_identifier` | Complete native identifier at `10:04`, as a string with `0x` followed by four lowercase hexadecimal digits, or `null`. |
| `native_label` | Exact dictionary label of this member as a string, or `null` when no label is defined. For a bit use the selected bit's label. |
| `value_type` | Exact dictionary `value_type` as a string, or `null` if unavailable. A bit member uses the dictionary type `bits`. Preserve the type for entries with no decode rule. |
| `receive_generation` | Generation that supplied the point observation as a decimal integer string, or `null` if unavailable. |

The identifier and `body.device_class` describe the native unit. Resolve
them from complete identity evidence scoped to the same interface, family,
unit and generation. Preserve an observed but unclassified identifier with
class `unknown`. Where identity evidence is incomplete or unavailable, use
`null` for the identifier and `unknown` for class. A late identity
observation in the same generation can enrich an existing member without
moving it. The receive generation and receipt stay with the retained point
observation across partial updates and fenced reads. These fields establish
neither an equipment identity nor a semantic resource.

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

The method accepts optional exact `interface_instance` and `member` filters.
A `member` filter requires `interface_instance`. An optional integer `limit`
defaults to 256 and accepts values from 1 through 256 inclusive. Invalid
filter combinations and limits are argument errors.

Select the matching registered point members, then sort by ascending
interface instance and local member name in bytewise lexical order. The
fixed-width hexadecimal segments put unit, type and coordinate in numeric
order within each preceding segment. Apply the limit after sorting,
independently of binding or publication order.

The result contains `records` and a boolean `truncated`. Return at most
`limit` whole records and set `truncated` to true exactly when additional
matching records were omitted. An empty selection returns an empty array
with `truncated: false`. An exact lookup of an unregistered member keeps
the managed missing-member error. Each record preserves its complete
available native value, following the [opaque-cell evidence boundary](vrf-canbus.md#bounded-opaque-cell-projection).
A record limit never trims raw bytes or replaces evidence with a summary.

## Synthetic Example

The unaligned [register vector](gree-vrf-can-register-model-vectors.json)
starts with frame bytes `13 01 80`. For `C = S = 0x13`, the dictionary
position is container `0x02`, bit 3. The frame offset is zero, so the read
uses bit 0 of the first value byte `0x01` and returns raw `01`. The next
frame starts at `0x14`. The vector retains the value at `0x13` from the
first frame and reads `0x14` from the second. The addressed-data
member for the first bit is `point.addressed_data.20.1f.0013.bit`.

This result contains one synthetic `IndoorEnvTemp` record with a
one-millisecond receipt and a generation whose device identifier is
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
  "truncated": false
}
```
