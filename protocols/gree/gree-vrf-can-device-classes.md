# Gree VRF CAN Device Classes

## Status and Relationship

Declared from the vendor documentation. `gree-vrf-can` is qualified with
these pages as its specification evidence. The hardware test level is recorded
per class. The publication basis is stated in the
[protocol index](README.md#publication-basis).

A device class tells which unit addresses a register set belongs to and which
display offset applies. The class is keyed by the family and profile
identifier in register `10:04` of the
[register model](gree-vrf-can-register-model.md). The machine-readable table
is [gree-vrf-can-device-classes.json](gree-vrf-can-device-classes.json).

## Classes

| Class | Identifiers | Unit range | Display offset |
| --- | ---: | --- | ---: |
| Outdoor unit | 36 | system values at `0x08`; module values at `0x08..0x0b` | 7 |
| Indoor unit | 57 | `0x20..0x6f` | 31 |
| Hot-water unit | 2 | `0x20..0x6f` | 31 |
| Water tank | 1 | `0x20..0x6f` | 31 |

The display number of a unit is its address minus the display offset. It is
presentation only and never an identity.

Identifiers per class:

| Class | Identifiers at `10:04` |
| --- | --- |
| Outdoor unit | `0x0603`, `0x6030` to `0x6034`, `0x6037` to `0x6039`, `0x6062` to `0x6064`, `0x6066` to `0x606a`, `0x606e`, `0x6070`, `0x607a`, `0x607b`, `0x607d`, `0x6082`, `0x6083`, `0x6089`, `0x608a`, `0x608c`, `0x6090`, `0x6094` to `0x6097`, `0x609a` to `0x609c`, `0x609f` |
| Indoor unit | `0x4021`, `0x6040` to `0x605e`, `0x6071` to `0x6076`, `0x6079`, `0x607f`, `0x6080`, `0x6084` to `0x6088`, `0x608b`, `0x608d` to `0x608f`, `0x6091`, `0x6092`, `0x6098`, `0x6099`, `0x609d`, `0x60a1`, `0x60ff` |
| Hot-water unit | `0x6036`, `0x6065` |
| Water tank | `0x6035` |

The enumeration of `10:04` also lists `0x6093`, which belongs to no class.
The native labels of the identifiers are in the
[identity slice](dictionary/identity.json) of the dictionary.

## Profile Identity and Selection

- A profile is identified by `10:04` together with the device protocol
  version `10:02`. The general protocol version `10:00` is kept beside them.
- Two similar commercial names do not make one profile, and an identifier
  does not name a commercial model.
- Every class profile is defined for device protocol version 1 and general
  protocol version 1. Devices in one system report `0x000a` for both
  registers. A rule that relates the two values is not established.
- A device that reports a protocol version other than the class profile is
  decoded with that profile and the mismatch is marked.
- A reference lookup takes `10:04` and `10:02`, tries the exact version
  first, then higher versions up to 255, then lower versions down to 0. This
  order does not establish compatibility between versions, and a consumer
  reports the versions as read.

## Reference Sets

Each class profile lists a set of register coordinates for display. A set is
a display selection: it is not a capability list and not a write permission.
A register absent from a set can still be present on the bus, and a register
in a set is not shown to be present, supported or writable on any device.

The sets are in `reference_sets` of
[gree-vrf-can-device-classes.json](gree-vrf-can-device-classes.json). A set
has its `set` number, its `class`, its `profile_ids`, its `count` and its
`coordinates`. The coordinates are grouped by register type as two-digit
lowercase hexadecimal numbers in ascending order, separated by one space. A
coordinate is the byte coordinate of a value start or the bit coordinate
`8 * container + bit` of a bit, as the
[dictionary](gree-vrf-can-dictionary.md#entry-schema) defines them. Only
profiles with identical sets share an entry: the 96 classified identifiers
have 30 selections, and two profiles of one class with different sets have
different entries. The identifier `0x6093` belongs to no class and has no
selection. It is the one enumeration value of `10:04` that is left out, so
the sets cover 96 identifiers and not the 97 of the enumeration.

| Set | Class | Profiles | Identifiers | Coordinates |
| ---: | --- | ---: | --- | ---: |
| 1 | Outdoor | 3 | `0x0603`, `0x608a`, `0x609b` | 403 |
| 2 | Outdoor | 1 | `0x6030` | 353 |
| 3 | Outdoor | 2 | `0x6031`, `0x607d` | 372 |
| 4 | Outdoor | 1 | `0x6032` | 249 |
| 5 | Outdoor | 1 | `0x6033` | 245 |
| 6 | Outdoor | 1 | `0x6034` | 287 |
| 7 | Outdoor | 1 | `0x6037` | 430 |
| 8 | Outdoor | 1 | `0x6038` | 403 |
| 9 | Outdoor | 1 | `0x6039` | 377 |
| 10 | Outdoor | 1 | `0x6062` | 395 |
| 11 | Outdoor | 1 | `0x6063` | 380 |
| 12 | Outdoor | 1 | `0x6064` | 286 |
| 13 | Outdoor | 1 | `0x6066` | 241 |
| 14 | Outdoor | 1 | `0x6067` | 409 |
| 15 | Outdoor | 1 | `0x6068` | 436 |
| 16 | Outdoor | 1 | `0x6069` | 252 |
| 17 | Outdoor | 1 | `0x606a` | 378 |
| 18 | Outdoor | 1 | `0x606e` | 251 |
| 19 | Outdoor | 1 | `0x6070` | 230 |
| 20 | Outdoor | 7 | `0x607a`, `0x607b`, `0x6082`, `0x608c`, `0x6094`, `0x6097`, `0x609a` | 241 |
| 21 | Outdoor | 1 | `0x6083` | 385 |
| 22 | Outdoor | 1 | `0x6089` | 407 |
| 23 | Outdoor | 1 | `0x6090` | 391 |
| 24 | Outdoor | 1 | `0x6095` | 437 |
| 25 | Outdoor | 1 | `0x6096` | 492 |
| 26 | Outdoor | 1 | `0x609c` | 251 |
| 27 | Outdoor | 1 | `0x609f` | 433 |
| 28 | Indoor | 57 | all 57 indoor identifiers | 196 |
| 29 | Hot-water | 2 | `0x6036`, `0x6065` | 162 |
| 30 | Tank | 1 | `0x6035` | 135 |

The outdoor class has 27 selections for its 36 identifiers, the other three
classes one each. Across the 30 selections there are 868 distinct
coordinates and 23,669 profile-coordinate pairs, counting a coordinate once
for each profile that lists it.

### Reconciliation with the Dictionary

`reference_reconciliation` compares every coordinate with the six
[dictionary slices](gree-vrf-can-dictionary.md#files). A coordinate has
exactly one outcome:

| Outcome | Meaning | Coordinates | Pairs |
| --- | --- | ---: | ---: |
| `value_start` | the start of a value entry | 384 | 11,306 |
| `named_bit` | a bit that a bit container names | 470 | 12,335 |
| `label_only` | a label-only entry, which has no definition | 3 | 5 |
| `unnamed_bit_in_container` | a bit of a declared container that the container does not name | 3 | 9 |
| `unresolved` | no entry, no named bit and no declared container | 8 | 14 |

Only `value_start` and `named_bit` coordinates have a definition. The first
byte of a value is its start; the second byte of a width-2 value is not a
start. A `label_only` coordinate keeps its label and has no unit,
enumeration or effect. The three `label_only` coordinates are the
label-only bit `3d:10` and the label-only values `40:12` and `40:13`. The
three unnamed bits are `3d:0d`, `3d:0e` and `3d:0f`, bits 5 to 7 of the
declared container `3d:01`, which names only its bit 0; the profiles
`0x0603`, `0x608a` and `0x609b` list all three. `reference_reconciliation`
lists these coordinates and the unresolved ones with their profiles, and the
validator derives the outcome of every coordinate from the dictionary again.
A coordinate without an entry is never counted as a dictionary match and a
missing byte is never read as zero.

The unresolved coordinates and the profiles whose sets list them:

| Coordinate | Profiles |
| --- | --- |
| `11:09` | `0x6095`, `0x6096` |
| `1e:3a` | `0x6095`, `0x6096` |
| `1e:3b` | `0x6095`, `0x6096` |
| `1e:3c` | `0x6095`, `0x6096` |
| `21:39` | `0x6038`, `0x6089`, `0x6095` |
| `31:aa` | `0x606a` |
| `40:14` | `0x6096` |
| `73:44` | `0x6095` |

These are 14 profile-coordinate pairs on five profiles: `0x6038`, `0x606a`,
`0x6089`, `0x6095` and `0x6096`. Nothing here assigns a byte, label, width,
unit or meaning to them; the dictionary slices stay unchanged until a
definition of those positions is stated.

What this establishes: the exact profile membership of each selection and
which coordinates the dictionary defines. What it does not establish: that a
profile supports a listed register, that a coordinate means the same in two
classes, the identity of a parameter beyond its dictionary entry, or any
write permission. The sets add nothing to the lookup order or to the
selectors of the two sections around them.

## State Projection Selectors

The [CAN bus contract](vrf-canbus.md#active-maps) selects map `M115` for
eleven identifiers. Eight of them are indoor-unit identifiers: `0x605d`,
`0x6079`, `0x6084`, `0x608d`, `0x608e`, `0x6091`, `0x6098` and `0x6099`. The
identifiers `0x60a0`, `0x60a4` and `0x60a9` belong to no class and to no
enumeration value of `10:04`. That `M115` corresponds to one device class is
not established.

## Not Established

- Unit ranges for mode converters, fresh-air units, wired controllers and
  central controllers.
- The commercial model behind an identifier.
- The meaning of `0x60a0`, `0x60a4` and `0x60a9`, and the class of `0x6093`.
- The relation between the reported version `0x000a` and the profile
  version 1.
- A definition for the eight unresolved display coordinates and for the
  three unnamed bits of `3d:01`.
