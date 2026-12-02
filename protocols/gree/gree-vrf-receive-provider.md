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

## Offline evidence

The [registry provider at the reviewed revision](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/804ee8a6e76f3f938aadd7f385dd02b645515458/gree_vrf_provider.go)
defines generation fencing, image retention and typed lookup. The
[register snapshot replay](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/804ee8a6e76f3f938aadd7f385dd02b645515458/gree_vrf_provider_registers_test.go)
covers the outdoor and indoor identities, typed points, the bound and a stop
and restart. The
[receive-only boundary test](https://github.com/Project-Helianthus/helianthus-canbusreg/blob/804ee8a6e76f3f938aadd7f385dd02b645515458/gree_vrf_provider_test.go#L408)
checks that the provider has no transmit path.
