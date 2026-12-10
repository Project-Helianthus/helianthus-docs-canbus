# Gree VRF CAN Typed-Point MCP Candidate Boundary V1

## Scope and Safety

This is a read-only contract for native observations from retained register
images. It defines no write, probe or request operation. Candidate status
describes this read contract. Physical qualification is recorded separately
in the [qualification card](gree-vrf-can-qualification-card-v1.md). The
[opaque-cell boundary](gree-vrf-can-opaque-cell-mcp-v1.md) continues to describe
the specialised state-cell projection.

## Managed Namespace

Read points through the existing generic native namespace of the managed CAN
driver. The [managed point member contract](gree-vrf-receive-provider.md#managed-driver-native-point-members)
defines the interface instance scope and the member name
`point.<family>.<unit>.<type>.<coordinate>.<kind>`. The family is `data` or
`addressed_data`. The two families remain distinct even at equal unit, type
and coordinate. Device-class resolution updates evidence on the same member.

The [parameter dictionary](gree-vrf-can-dictionary.md#names) supplies
noncanonical label text. A semantic resource identity and any canonical
snake_case name require an explicit mapping owned by the consuming semantic
contract. The thermal mapping must establish its own correspondence from a
native member to a semantic resource. Native member names remain
coordinate-based for every point.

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

The dictionary supplies the native label and value type. The receive
provider resolves class from a complete identifier at `10:04` and tracks
the image's receive generation. The identifier and resolved class describe
the native unit. The generation records the receive context. The dictionary
label and value type describe the native coordinate and its decoding. A
candidate enriched view can carry this additional evidence. The managed body
has no device identifier, dictionary label, value type, or receive-generation
field. Semantic resource identity requires the consuming mapping even when
all this evidence is available.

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

For a candidate record set, use ascending interface instance and local
member name in lexical order. The fixed-width hexadecimal segments put
unit, type and coordinate in numeric order within each preceding segment.
The driver sorts previously stored local names when binding them and
binds newly observed points as they arrive. Registry enumeration order,
result limits and truncation remain properties of the generic read surface.
This contract defines no separate list operation.

## Synthetic Example

The unaligned [register vector](gree-vrf-can-register-model-vectors.json)
starts with frame bytes `13 01 80`. For `C = S = 0x13`, the dictionary
position is container `0x02`, bit 3. The frame offset is zero, so the read
uses bit 0 of the first value byte `0x01` and returns raw `01`. The next
frame starts at `0x14`. The vector retains the value at `0x13` from the
first frame and reads `0x14` from the second. The addressed-data
member for the first bit is `point.addressed_data.20.1f.0013.bit`.

This single-record set wraps a managed member body with its synthetic
interface instance and local name. The wrapper illustrates the candidate
ordering context. The body shows the dictionary observation for
`IndoorEnvTemp` with a synthetic one-millisecond receipt.

```json
[
  {
    "interface_instance": "example",
    "member": "point.data.20.20.0000.byte",
    "body": {
      "device_class": "indoor",
      "raw": [122],
      "value": "22",
      "unit": "℃",
      "enumeration": "",
      "received_at": "1000000",
      "label_only": false,
      "validity": "good"
    }
  }
]
```
