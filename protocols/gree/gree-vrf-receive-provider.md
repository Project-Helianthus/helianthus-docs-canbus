# Gree VRF Receive-Provider Snapshots

The receive-only registry provider groups register images by native identifier
family and unit on the configured CAN interface. A unit snapshot carries its
source generation and the device class resolved from a complete device
identifier at coordinate `10:04`. Typed points come from the retained image for
the selected register type. Their presence and decoding follow the
[CAN register model](gree-vrf-can-register-model.md).

The provider counts refused new images when its per-interface image bound is
reached. A refused identity image supplies no device class. A frame's existing
opaque map projection can still be updated. Frames for an already retained
image can continue updating that image. Snapshots are detached, and only the
active receive generation can update them. Historical units remain visible
with their previous generation until replaced or evicted.

## Managed driver native point members

The managed CAN driver's generic native namespace scopes each point to the
interface instance. Its local name is
`point.<family>.<unit>.<type>.<coordinate>.<kind>`. Family is `data` or
`addressed_data`. Unit and type use two hexadecimal digits and coordinate
uses four. Kind is `byte`, `bit`, or `container`. The point body makes the
observed device class available as evidence.

A data report and an addressed-data report for the same coordinates are
available through separate members. Resolving the device class updates the
point evidence on the existing member. Presentation results add the
`presentation.` prefix to that same point name.
[Managed driver code](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/b43b6ab6ec8d77e509b6f4ece1f5ca48aa408633/driver/can_factory_gree.go)
and [offline namespace replay](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/b43b6ab6ec8d77e509b6f4ece1f5ca48aa408633/driver/can_factory_gree_member_test.go) cover this contract.

The [typed-point MCP contract](gree-vrf-can-typed-point-mcp-v1.md#managed-namespace)
defines the logical identifier `can.v1.read` over these same members,
including the candidate record fields, ordering and result limit. The
identifier names the record contract.
`can.v1.read` is no tool.
An MCP client reads these points with the generic Gateway MCP tools.
[Gateway MCP namespace contract](https://github.com/Project-Helianthus/helianthus-gateway/blob/main/docs/architecture/mcp-namespaces.md)

To list the points of an interface, use `driver_members_list`. Call
`driver_namespaces_list` first for the interface instance in its `canbusreg`
entry and the `root` node ID. Call `driver_members_list` with `namespace` set to
`canbusreg`, that `instance`, `node` set to `root` and a `page_size`, and call
it again with the `node` of each entry of kind `node`. The points are the
attribute entries whose `key.local` starts with `point.`. While an answer
carries `next`, send it as `page_token` together with the returned `cut`.

To read one point, call `driver_member_get` with the `key` of its entry:
`namespace`, `instance`, `node` and `local`. The `local` value is the
`point.<family>.<unit>.<type>.<coordinate>.<kind>` name described above.

## Additional native point fields

The baseline managed read returns the
[existing `canbusreg.native.point` properties](gree-vrf-can-typed-point-mcp-v1.md#point-evidence).
The following additive contract specifies upcoming CAN registry behavior.
The registry always emits these four properties at the top level of the
existing JSON body, using `null` for each unavailable field. It keeps the
schema, member key, existing fields and their omission rules, raw bytes,
receipt and validity. The candidate MCP record projects the four fields
outside `body`.

| JSON field | Representation and evidence |
| --- | --- |
| `device_identifier` | The complete native `10:04` value, encoded as `0x` followed by four lowercase hexadecimal digits, or `null`. |
| `native_label` | The exact native label on the applicable dictionary entry, or the selected bit's own label for a bit member. A missing or unresolved label is `null`. |
| `value_type` | The exact native dictionary type, including `bits` for a bit or container member, or `null` when the type is unresolved or undefined. A declared type survives an unavailable decode. |
| `receive_generation` | The generation of the frame that supplied the retained point observation, encoded as a decimal integer string, or `null`. |

### Identity and dictionary evidence

Associate an identifier only with observations from the same configured
interface instance, identifier family, native unit and receive lifetime.
Both bytes at `10:04` must come from one covering observation under the
[register rules](gree-vrf-can-register-model.md#register-coordinates-and-frame-rules).
Keep partial bytes as evidence without joining fragments into an identifier.
Keep `data` and `addressed_data` associations independent. A class, unit
range or protocol version cannot supply an identifier. A complete applicable
identifier remains available even if it has no known class.

Resolve the entry using the applicable class context, register type, native
coordinate and member kind, following the [dictionary](gree-vrf-can-dictionary.md#reading-the-dictionary).
Use the selected bit label at the dictionary coordinate, independently of
the payload bit offset. `enumeration` keeps its role as a label for the
reported value. A class-independent definition can supply its label and
type before identity arrives. If class-dependent selection is unresolved,
the affected fields stay `null`. Candidate labels and English renderings
alone supply no exact native label. Missing annotations leave valid raw
observations available.

An individual observation can exist before identity. When complete late
identity establishes an association in the same scope and receive lifetime,
the registry can enrich that existing member without changing its observation.
If evidence shows an association is mismatched, invalidate it and return
`null` for the identifier and any annotations that depend on the association.
Preserve the observation, including its raw bytes, original receipt and
generation. A conflicting identifier cannot retroactively identify the
retained observation.

### Observation lifetime

Retain the generation with the observation that covered the point's full
width. Disjoint or narrower overlapping updates, late identity and unrelated
observations leave the retained receipt and generation with that observation.
Neither a descriptor's `state.generation` nor a newer unit snapshot supplies
the retained point's observation generation. During fencing, stop or
restart, any stale value that remains readable keeps its own receipt and
established generation. A fresh complete observation can replace it in the
new lifetime. Identity evidence from that lifetime applies only to its own
observations.

### Synthetic replay cases

The additional fields call for the following checks on the registry read.
Use separate observations per point and check zero transmissions in each
sequence. These reads add no command, probe or request and leave the
[opaque candidate projection](gree-vrf-can-opaque-cell-mcp-v1.md) independent.

| Sequence | Expected read |
| --- | --- |
| Read both families before identity. Send partial `10:04` evidence, then a complete identifier for only one family. Vary interface instance, family, unit and receive lifetime independently. | Each member retains its own raw bytes and key. Partial evidence supplies no identifier. Only the matching association can enrich an earlier observation. A complete unclassified identifier retains its exact format with class `unknown` when unresolved. |
| Resolve a late identity, then observe a conflicting complete identifier while the earlier point is retained. | Invalidate the mismatched association without discarding the retained observation or applying the new identifier to it. |
| Read an ordinary value, both clear and set observations of `1e:00` bit 0, and a raw point with unresolved annotations. | The fault bit keeps `IDUTotalSta` and `bits` for both observations, while its `enumeration` reads `Normal` or `Error`. Unresolved fields are explicit `null` and the raw point remains readable. |
| Follow a complete point with narrower overlapping and disjoint updates. Fence the observation, stop and restart, then supply a fresh complete observation. | A readable stale value keeps its earlier receipt and observation generation even after the descriptor advances. The fresh value carries its own generation. Any observation with unknown generation returns `null`. |

## Offline evidence

The [registry provider at the reviewed revision](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/804ee8a6e76f3f938aadd7f385dd02b645515458/gree_vrf_provider.go)
defines generation fencing, image retention and typed lookup. The
[register snapshot replay](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/804ee8a6e76f3f938aadd7f385dd02b645515458/gree_vrf_provider_registers_test.go)
covers the outdoor and indoor identities, typed points, the bound and a stop
and restart. The
[receive-only boundary test](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/804ee8a6e76f3f938aadd7f385dd02b645515458/gree_vrf_provider_test.go#L408)
checks that the provider has no transmit path.
These historical checks cover the baseline provider. The synthetic cases
above specify evidence for the upcoming managed fields.
