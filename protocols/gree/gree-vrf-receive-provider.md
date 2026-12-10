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
defines `can.v1.read` over these same members, including the candidate
record fields, ordering and result limit.

## Offline evidence

The [registry provider at the reviewed revision](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/804ee8a6e76f3f938aadd7f385dd02b645515458/gree_vrf_provider.go)
defines generation fencing, image retention and typed lookup. The
[register snapshot replay](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/804ee8a6e76f3f938aadd7f385dd02b645515458/gree_vrf_provider_registers_test.go)
covers the outdoor and indoor identities, typed points, the bound and a stop
and restart. The
[receive-only boundary test](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/804ee8a6e76f3f938aadd7f385dd02b645515458/gree_vrf_provider_test.go#L408)
checks that the provider has no transmit path.
