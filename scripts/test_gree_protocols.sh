#!/usr/bin/env bash
set -euo pipefail

mkdir -p .tmp
export TMPDIR="${PWD}/.tmp"

python3 scripts/validate_gree_protocols.py

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

copy_gree() {
  local dest=$1
  mkdir -p "$dest/protocols/gree"
  cp protocols/LICENSE "$dest/protocols/LICENSE"
  tar -c -f - -C protocols/gree . | tar -C "$dest/protocols/gree" -x -f -
}

expect_fail() {
  local label=$1
  local root=$2
  local needle=$3
  if python3 scripts/validate_gree_protocols.py --root "$root" >"$work/out.txt" 2>"$work/err.txt"; then
    echo "expected validator rejection for $label" >&2
    exit 1
  fi
  if ! grep -F -q -- "$needle" "$work/err.txt"; then
    echo "expected validator failure for $label to mention: $needle" >&2
    cat "$work/err.txt" >&2
    exit 1
  fi
}

mutate_json() {
  local path=$1
  local mode=$2
  python3 - "$path" "$mode" "${3-}" <<'PY'
import json
import sys

path, mode, refrigerant = sys.argv[1:]
value = json.load(open(path, encoding="utf-8"))
if mode == "split-register":
    value[1]["reads"][0].update(raw="3412", receipt=2)
elif mode == "drop-bit-register":
    value[:] = [vector for vector in value if not vector.get("bits", False)]
elif mode == "checksum":
    value["checksum"]["table"][0] = "0x01"
elif mode == "duplicate-key":
    value["entries"].append(json.loads(json.dumps(value["entries"][0])))
elif mode == "unknown-type":
    value["entries"][0]["value_type"] = "notAType"
elif mode == "duplicate-class":
    identifiers = value["classes"]
    identifiers["indoor_unit"]["identifiers"][0]["identifier"] = identifiers["outdoor_unit"]["identifiers"][0]["identifier"]
elif mode == "incorrect-selector-class":
    value["m115_selectors"][0]["class"] = None
elif mode == "overlap":
    value["entries"][0]["width"] = 4
elif mode == "unresolved":
    for item in value["maps"]:
        if item.get("name") == "M94":
            item["entries"][0]["source_key"] = "0x0001"
            break
elif mode == "wrong-map-width":
    value["maps"][0]["entries"][0]["source_key"] = "0x101b"
elif mode == "changed-label-only-count":
    for row in value["maps"][0]["entries"]:
        if row["source_key"] == "0x2111":
            row["source_key"] = "0x2114"
            break
elif mode == "missing-label-only":
    value["entries"] = [row for row in value["entries"] if (row["type"], row.get("coordinate")) != ("0x71", "0x15")]
elif mode == "missing-command-conflict":
    del value["entries"][0x2b]["conflict"]
elif mode == "missing-setting-conflict":
    for row in value["entries"]:
        if (row["type"], row.get("coordinate")) == ("0x71", "0xb5"):
            del row["conflict"]
            break
elif mode == "electrical-true":
    value["claims"]["electrical"] = True
elif mode == "live-true":
    value["claims"]["live"] = True
elif mode == "writes-safe-true":
    value["claims"]["writes_safe"] = True
elif mode == "writes-enabled-false":
    value["claims"]["writes_enabled"] = False
elif mode == "acceptance-true":
    value["write_policy"]["acceptance_claim"] = True
elif mode == "delivery-true":
    value["write_policy"]["delivery_claim"] = True
elif mode == "enabled-false":
    value["write_policy"]["enabled"] = False
elif mode == "safety-restored":
    value["write_policy"]["safety"] = "unsafe"
elif mode == "profile-b-true":
    value["write_policy"]["profile_b_mapping"] = True
elif mode == "profile-b-removed":
    del value["write_policy"]["profile_b_mapping"]
elif mode == "extra-table-value":
    value["tables"][refrigerant]["values"].append("1")
elif mode == "wrong-table-length":
    value["tables"][refrigerant]["entries"] -= 1
elif mode == "wrong-first-index":
    value["tables"][refrigerant]["first_index"] += 1
elif mode == "wrong-last-index":
    value["tables"][refrigerant]["last_index"] -= 1
elif mode == "stale-vector-index":
    vectors = next(converter["vectors"] for converter in value["converters"] if converter["name"] == "CeVskPa")
    vector = next(vector for vector in vectors if vector["refrigerant"] == refrigerant and vector["index"] == 0)
    vector["x"] = {"R410A": "71", "R22": "70"}[refrigerant]
elif mode == "pressure-outside-table":
    vectors = next(converter["vectors"] for converter in value["converters"] if converter["name"] == "CeVskPa")
    vector = next(vector for vector in vectors if vector["refrigerant"] == refrigerant and vector["pressure_kpa"] is None)
    vector["pressure_kpa"] = "1"
elif mode == "fractional-and-below-range":
    vectors = next(converter["vectors"] for converter in value["converters"] if converter["name"] == "CeVskPa")
    for name, zero_index, zero_pressure, below_range in (
        ("R410A", 70, "804", "-71"),
        ("R22", 56, "497.59", "-57"),
    ):
        for x in ("-0.9", "0.9"):
            vectors.append(dict(refrigerant=name, x=x, index=zero_index, pressure_kpa=zero_pressure))
        vectors.append(dict(refrigerant=name, x=below_range, index=-1, pressure_kpa=None))
elif mode == "ref-missing-profile":
    value["reference_sets"]["sets"][0]["profile_ids"].pop()
elif mode == "ref-pseudo-entry":
    value["reference_sets"]["sets"][0]["profile_ids"].append("0x6093")
elif mode == "ref-duplicate-coordinate":
    coordinates = value["reference_sets"]["sets"][0]["coordinates"]
    coordinates["0x10"] = coordinates["0x10"].split(" ")[0] + " " + coordinates["0x10"]
elif mode == "ref-omitted-reference":
    coordinates = value["reference_sets"]["sets"][0]["coordinates"]
    coordinates["0x10"] = " ".join(coordinates["0x10"].split(" ")[:-1])
elif mode == "ref-displaced-reference":
    coordinates = value["reference_sets"]["sets"][0]["coordinates"]
    items = coordinates["0x10"].split(" ")
    items[-1] = "ff"
    coordinates["0x10"] = " ".join(items)
elif mode == "ref-displaced-between-sets":
    first, second = value["reference_sets"]["sets"][0]["coordinates"], value["reference_sets"]["sets"][1]["coordinates"]
    type_name, moved = next(
        (name, item)
        for name, text in first.items()
        if name in second
        for item in text.split(" ")
        if item not in second[name].split(" ")
    )
    items = first[type_name].split(" ")
    items.remove(moved)
    first[type_name] = " ".join(items)
    second[type_name] = " ".join(sorted(second.get(type_name, "").split() + [moved]))
elif mode == "ref-unresolved-as-match":
    reconciliation = value["reference_reconciliation"]
    reconciliation["resolution"]["unresolved"]["coordinates"] -= 1
    reconciliation["resolution"]["unresolved"]["profile_coordinate_pairs"] -= 2
    reconciliation["resolution"]["value_start"]["coordinates"] += 1
    reconciliation["resolution"]["value_start"]["profile_coordinate_pairs"] += 2
    reconciliation["unresolved"] = [row for row in reconciliation["unresolved"] if row["coordinate"] != "11:09"]
elif mode == "ref-unresolved-hidden":
    reconciliation = value["reference_reconciliation"]
    reconciliation["unresolved"] = [row for row in reconciliation["unresolved"] if row["coordinate"] != "73:44"]
elif mode == "ref-unresolved-profiles":
    value["reference_reconciliation"]["unresolved"][0]["profile_ids"].pop()
elif mode == "ref-unnamed-hidden":
    value["reference_reconciliation"]["unnamed_bit_in_container"].pop()
elif mode == "ref-total-changed":
    value["reference_reconciliation"]["distinct_coordinates"] -= 1
elif mode == "ref-reconciliation-removed":
    del value["reference_reconciliation"]
else:
    raise SystemExit(f"unknown mutation {mode}")
open(path, "w", encoding="utf-8").write(json.dumps(value, indent=2, ensure_ascii=True) + "\n")
PY
}

converter_file=gree-vrf-can-presentation-converters.json
for refrigerant in R410A R22; do
  for mode in extra-table-value wrong-table-length wrong-first-index wrong-last-index; do
    fixture="$work/$refrigerant-$mode"
    copy_gree "$fixture"
    mutate_json "$fixture/protocols/gree/$converter_file" "$mode" "$refrigerant"
    expect_fail "$refrigerant $mode" "$fixture/protocols/gree" "CeVskPa $refrigerant table length or index range changed"
  done

  fixture="$work/$refrigerant-stale-vector-index"
  copy_gree "$fixture"
  mutate_json "$fixture/protocols/gree/$converter_file" stale-vector-index "$refrigerant"
  expect_fail "$refrigerant stale vector index" "$fixture/protocols/gree" "CeVskPa $refrigerant vector index"

  fixture="$work/$refrigerant-pressure-outside-table"
  copy_gree "$fixture"
  mutate_json "$fixture/protocols/gree/$converter_file" pressure-outside-table "$refrigerant"
  expect_fail "$refrigerant pressure outside table" "$fixture/protocols/gree" "table value changed"
done

fractional="$work/fractional-and-below-range"
copy_gree "$fractional"
mutate_json "$fractional/protocols/gree/$converter_file" fractional-and-below-range
python3 scripts/validate_gree_protocols.py --root "$fractional/protocols/gree"
echo "saturation table mutation checks passed"

checksum="$work/checksum"
copy_gree "$checksum"
mutate_json "$checksum/protocols/gree/gree-vrf-uart.json" checksum
expect_fail "changed checksum entry" "$checksum/protocols/gree" "UART checksum table entry"

duplicate="$work/duplicate-key"
copy_gree "$duplicate"
mutate_json "$duplicate/protocols/gree/dictionary/identity.json" duplicate-key
expect_fail "duplicated dictionary key" "$duplicate/protocols/gree" "duplicated dictionary key"

for mode in duplicate-class incorrect-selector-class; do
  copy_gree "$work/$mode"
  mutate_json "$work/$mode/protocols/gree/gree-vrf-can-device-classes.json" "$mode"
  expect_fail "$mode" "$work/$mode/protocols/gree" "device-class"
done

expect_reference_fail() {
  local mode=$1
  local needle=$2
  local fixture="$work/$mode"
  copy_gree "$fixture"
  mutate_json "$fixture/protocols/gree/gree-vrf-can-device-classes.json" "$mode"
  expect_fail "$mode" "$fixture/protocols/gree" "$needle"
}

python3 scripts/validate_gree_protocols.py >"$work/reference-out.txt"
reference_line="device-class reference sets: 30 selections, 96 profiles, 868 coordinates, 23669 profile-coordinate pairs; 8 unresolved coordinates on 5 profiles"
if ! grep -F -q "$reference_line" "$work/reference-out.txt"; then
  echo "expected validator output: $reference_line" >&2
  exit 1
fi
expect_reference_fail ref-missing-profile "device-class reference sets: profile membership"
expect_reference_fail ref-pseudo-entry "device-class reference sets: profile membership"
expect_reference_fail ref-duplicate-coordinate "duplicated coordinate"
expect_reference_fail ref-omitted-reference "coordinate count changed"
expect_reference_fail ref-displaced-reference "does not match the dictionary"
expect_reference_fail ref-displaced-between-sets "coordinate count changed"
expect_reference_fail ref-unresolved-as-match "reconciliation totals changed"
expect_reference_fail ref-unresolved-hidden "reconciliation totals changed"
expect_reference_fail ref-unresolved-profiles "reconciliation totals changed"
expect_reference_fail ref-unnamed-hidden "reconciliation totals changed"
expect_reference_fail ref-total-changed "reconciliation totals changed"
expect_reference_fail ref-reconciliation-removed "device-class reference reconciliation is missing"

unknown="$work/unknown-type"
copy_gree "$unknown"
mutate_json "$unknown/protocols/gree/dictionary/identity.json" unknown-type
expect_fail "unknown value type" "$unknown/protocols/gree" "unknown value type"

overlap="$work/overlap"
copy_gree "$overlap"
mutate_json "$overlap/protocols/gree/dictionary/identity.json" overlap
expect_fail "overlapping value" "$overlap/protocols/gree" "overlapping value"

unresolved="$work/unresolved"
copy_gree "$unresolved"
mutate_json "$unresolved/protocols/gree/gree-vrf-can-profile.json" unresolved
expect_fail "unresolved map row" "$unresolved/protocols/gree" "unresolved map row"

wrong_map_width="$work/wrong-map-width"
copy_gree "$wrong_map_width"
mutate_json "$wrong_map_width/protocols/gree/gree-vrf-can-profile.json" wrong-map-width
expect_fail "wrong map source width" "$wrong_map_width/protocols/gree" "unresolved map row 0x101b"

changed_label_only_count="$work/changed-label-only-count"
copy_gree "$changed_label_only_count"
mutate_json "$changed_label_only_count/protocols/gree/gree-vrf-can-profile.json" changed-label-only-count
expect_fail "changed label-only count" "$changed_label_only_count/protocols/gree" "register dictionary label-only counts changed"

missing_label_only="$work/missing-label-only"
copy_gree "$missing_label_only"
mutate_json "$missing_label_only/protocols/gree/dictionary/settings.json" missing-label-only
expect_fail "missing label-only entry" "$missing_label_only/protocols/gree" "per-slice counts changed"

bad_command_conflict="$work/missing-command-conflict"
copy_gree "$bad_command_conflict"
mutate_json "$bad_command_conflict/protocols/gree/gree-vrf-command-map.json" missing-command-conflict
expect_fail "missing command conflict" "$bad_command_conflict/protocols/gree" "CAN command row 0x2b fields changed"

bad_setting_conflict="$work/missing-setting-conflict"
copy_gree "$bad_setting_conflict"
mutate_json "$bad_setting_conflict/protocols/gree/dictionary/settings.json" missing-setting-conflict
expect_fail "missing setting conflict" "$bad_setting_conflict/protocols/gree" "CAN command row 0x2b conflict has no matching dictionary marker"


for mode in electrical-true live-true writes-safe-true writes-enabled-false; do
  fixture="$work/can-$mode"
  copy_gree "$fixture"
  mutate_json "$fixture/protocols/gree/gree-vrf-can-profile.json" "$mode"
  expect_fail "$mode" "$fixture/protocols/gree" "CAN command metadata changed"
done

for mode in acceptance-true delivery-true enabled-false safety-restored; do
  fixture="$work/map-$mode"
  copy_gree "$fixture"
  mutate_json "$fixture/protocols/gree/gree-vrf-command-map.json" "$mode"
  expect_fail "$mode" "$fixture/protocols/gree" "CAN command metadata changed"
done

for mode in profile-b-true profile-b-removed; do
  fixture="$work/uart-$mode"
  copy_gree "$fixture"
  mutate_json "$fixture/protocols/gree/gree-vrf-uart.json" "$mode"
  expect_fail "$mode" "$fixture/protocols/gree" "UART profile_b_mapping changed"
done

values_absent="$work/values-absent"
copy_gree "$values_absent"
rm "$values_absent/protocols/gree/gree-vrf-can-value-types.json"
expect_fail "value-type vectors absent" "$values_absent/protocols/gree" "missing=gree-vrf-can-value-types.json"

slices_absent="$work/slices-absent"
copy_gree "$slices_absent"
rm "$slices_absent/protocols/gree/dictionary/identity.json" \
  "$slices_absent/protocols/gree/dictionary/temperatures-operating-state.json" \
  "$slices_absent/protocols/gree/dictionary/status-bits.json" \
  "$slices_absent/protocols/gree/dictionary/electrical-system.json" \
  "$slices_absent/protocols/gree/dictionary/settings.json" \
  "$slices_absent/protocols/gree/dictionary/remaining.json"
expect_fail "dictionary slices absent" "$slices_absent/protocols/gree" "dictionary/identity.json"

converter_json_absent="$work/converter-json-absent"
copy_gree "$converter_json_absent"
rm "$converter_json_absent/protocols/gree/gree-vrf-can-presentation-converters.json"
expect_fail "converter json absent" "$converter_json_absent/protocols/gree" "missing=gree-vrf-can-presentation-converters.json"

converter_md_absent="$work/converter-md-absent"
copy_gree "$converter_md_absent"
rm "$converter_md_absent/protocols/gree/gree-vrf-can-presentation-converters.md"
expect_fail "converter page absent" "$converter_md_absent/protocols/gree" "missing=gree-vrf-can-presentation-converters.md"

interface_absent="$work/interface-absent"
copy_gree "$interface_absent"
python3 - "$interface_absent/protocols/gree/gree-vrf-can-command-contract.md" <<'PY'
import sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
text = text.replace("exact configured CAN interface", "configured bus", 1)
open(path, "w", encoding="utf-8").write(text)
PY
expect_fail "configured interface omitted" "$interface_absent/protocols/gree" "command contract passive deadline matching"

generation_absent="$work/generation-absent"
copy_gree "$generation_absent"
python3 - "$generation_absent/protocols/gree/gree-vrf-can-command-contract.md" <<'PY'
import sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
text = text.replace("active lifecycle generation", "current session", 1)
open(path, "w", encoding="utf-8").write(text)
PY
expect_fail "active generation omitted" "$generation_absent/protocols/gree" "command contract passive deadline matching"

prerequisite="$work/prerequisite"
copy_gree "$prerequisite"
python3 - "$prerequisite/protocols/gree/gree-vrf-can-qualification-card-v1.md" <<'PY'
import sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
text += "\nOnly separately qualified facts can be promoted by a later owner.\n"
open(path, "w", encoding="utf-8").write(text)
PY
expect_fail "obsolete qualification prerequisite" "$prerequisite/protocols/gree" "obsolete qualification prerequisite"

named_source="$work/named-source"
copy_gree "$named_source"
python3 - "$named_source/protocols/gree/README.md" <<'PY'
import sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
text += (
    "\nPart of the material is corroborated by publicly recorded frames"
    " (https://github.com/jbasila/gree-gmv-esp32). Only frame layouts and"
    " raw values of that repository are used; its interpretations are not"
    " adopted.\n"
)
open(path, "w", encoding="utf-8").write(text)
PY
expect_fail "named external repository" "$named_source/protocols/gree" "names an external repository as a protocol source"

private_source="$work/private-source"
copy_gree "$private_source"
python3 - "$private_source/protocols/gree/README.md" <<'PY'
import sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
text += "\nFacts are taken from vendor documentation that is not public.\n"
open(path, "w", encoding="utf-8").write(text)
PY
expect_fail "named private documentation" "$private_source/protocols/gree" "names an external repository as a protocol source"

frame_source="$work/frame-source"
copy_gree "$frame_source"
python3 - "$frame_source/protocols/gree/README.md" <<'PY'
import sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
text += "\nPublic frames corroborate frame layouts and raw values.\n"
open(path, "w", encoding="utf-8").write(text)
PY
expect_fail "named frame source" "$frame_source/protocols/gree" "names an external repository as a protocol source"

oil_return="$work/oil-return"
copy_gree "$oil_return"
python3 - "$oil_return/protocols/gree/dictionary/status-bits.json" <<'PY'
import json
import sys
path = sys.argv[1]
value = json.load(open(path, encoding="utf-8"))
for entry in value["entries"]:
    for bit in entry.get("bits", []):
        if bit.get("label") == "BackOil1LineBackupError":
            bit["description"] = "Reported meaning: BackOil1LineBackupError termen neclar."
json.dump(value, open(path, "w", encoding="utf-8"), indent=2, ensure_ascii=True)
open(path, "a", encoding="utf-8").write("\n")
PY
expect_fail "oil-return description" "$oil_return/protocols/gree" "oil-return line description changed"

split_register="$work/split-register"
copy_gree "$split_register"
mutate_json "$split_register/protocols/gree/gree-vrf-can-register-model-vectors.json" split-register
expect_fail "split register read" "$split_register/protocols/gree" "register image vector never join from separate fragments"

bit_register="$work/bit-register"
copy_gree "$bit_register"
mutate_json "$bit_register/protocols/gree/gree-vrf-can-register-model-vectors.json" drop-bit-register
expect_fail "missing bit register vector" "$bit_register/protocols/gree" "register image vectors missing coverage: unaligned bits"
