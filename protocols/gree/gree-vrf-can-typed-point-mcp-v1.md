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
noncanonical label text. The consuming semantic mapping owns any promoted
snake_case names, including those for the thermal mapping. Native member
names remain coordinate-based for every point.

## Point Evidence

The interface scope and member name supply the point identity. The managed
member documentation also establishes observed device class as body evidence.
The table gives the candidate record content across that scope, the register
observation and its dictionary metadata. It describes evidence and its
availability. Exact serialized body fields, omission rules and validity
tokens require registry namespace verification.

| Evidence | Rule |
| --- | --- |
| Interface instance | Scope of the managed namespace and the retained image. |
| Family, unit and type | Native family and the seven-bit unit and register type. The unit is a register address within this interface. |
| Coordinate and kind | Start coordinate and member kind. A bit member uses the bit coordinate. Its bit index within the container is `coordinate % 8`. A container uses its byte index. |
| Device class and device identifier | Include class evidence when resolved. The provider resolves class from a complete identifier at `10:04`. Any identifier evidence is conditional on availability and represents the native profile identifier. |
| Native label and value type | Keep the applicable dictionary label and declared native type where defined. |
| Raw bytes | Retain the observed value bytes in coordinate order. Bit reads preserve the observed bit as `00` or `01`. |
| Decoded value, native unit and enumeration label | Decode using the native value type. Include unit and enumeration label where defined and applicable. Presentation conversion is a separate member. |
| Last receipt and receive generation | Attribute the value to the receipt that supplied its complete width and to the image's receive generation, where exposed. A retained historical generation does not establish current freshness. |
| Dictionary markers | Preserve `label_only` and `conflict` evidence where it applies. |

## Missing and Ambiguous Values

- **Absent.** With no complete observation of the required width, there is
  no point record and no zero, default or estimate. A partial update outside
  a point's span leaves that point intact. For a multi-byte point, a narrower
  overlapping update leaves the last complete value and its receipt intact.
  Bytes from different frames, image keys or receive generations are never
  combined to complete the value.
- **Unknown enumeration.** Keep the decoded number and omit the enumeration
  label. Unknown class leaves class-dependent interpretation unresolved.
- **Raw only.** A complete observation with no decode rule retains its raw
  bytes and available metadata. It has no decoded value.
- **`label_only`.** Retain raw bytes for an observed entry and mark its
  dictionary status. A candidate label carries no unit, enumeration or effect.
- **`conflict`.** Preserve the raw bytes and the conflict marker. Keep any
  independently defined mechanical decode and leave the disputed interpretation
  unresolved.

## Bounds and Ordering

The [register model](gree-vrf-can-register-model.md#register-coordinates-and-frame-rules)
defines the complete-width read and its [synthetic vectors](gree-vrf-can-register-model-vectors.json)
exercise a coordinate space of `0x00..0xff` for bytes or bits. The member
identity has two families, unit and type each in `0x00..0x7f`, and three
kinds. An exact interface and member key selects zero or one point. Only
retained images supply points.

For a candidate record set, use ascending interface instance and local
member name in lexical order. The fixed-width hexadecimal segments put
unit, type and coordinate in numeric order within each preceding segment.
The provider's per-interface retention limit and the generic namespace's
enumeration limit, truncation behaviour and listing order require registry
namespace verification. This contract defines no separate list operation.

## Synthetic Example

This single-record set illustrates the evidence model. The interface and
receipt are synthetic. Optional device evidence is omitted.

```json
[
  {
    "interface_instance": "example",
    "member": "point.data.20.20.0000.byte",
    "native_label": "IndoorEnvTemp",
    "value_type": "uint8Minus100",
    "raw_bytes": [122],
    "decoded_value": 22,
    "unit": "℃",
    "last_received_at": "1970-01-01T00:00:00Z"
  }
]
```
