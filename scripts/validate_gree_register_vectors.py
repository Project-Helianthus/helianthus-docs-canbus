"""Evaluate the synthetic public Gree VRF register image examples."""


def register_coordinates(frame, bits):
    data = bytes.fromhex(frame)
    if not 2 <= len(data) <= 8:
        raise AssertionError(f"register image vector frame must carry 2 to 8 bytes: {frame}")
    start, *values = data
    if bits:
        values = [(value >> bit) & 1 for value in values for bit in range(8)]
    if start + len(values) > 256:
        raise AssertionError(f"register image vector spans beyond coordinate 0xff: {frame}")
    return dict(enumerate(values, start))


def register_read(receipts, span):
    for receipt, coords in reversed(list(enumerate(receipts, 1))):
        if all(index in coords for index in span):
            return bytes(coords[index] for index in span).hex(), receipt
    return "", 0


def register_vector_receipts(vector, bit_types):
    name, identifier = vector["name"], vector["id"]
    bits = vector.get("bits", False)
    if identifier >> 14 not in (0xF7 << 7 | 0x7F, 0xE7 << 7 | 0x7F):
        raise AssertionError(f"register image vector {name}: expected a data-family identifier")
    if bits != ((identifier & 0x7F) in bit_types):
        raise AssertionError(f"register image vector {name}: coordinate kind disagrees with dictionary")
    if not vector["frames"] or not vector["reads"]:
        raise AssertionError(f"register image vector {name}: expected frames and reads")
    return [register_coordinates(frame, bits) for frame in vector["frames"]]


def check_register_vector_reads(vector, receipts, required):
    for read in vector["reads"]:
        coordinate, width = read["coordinate"], read["width"]
        span = range(coordinate, coordinate + width)
        got = register_read(receipts, span)
        want = read["raw"], read["receipt"]
        if got != want:
            raise AssertionError(
                f"register image vector {vector['name']} at {coordinate}: expected {want}, got {got}"
            )
        if not vector.get("bits", False) and width == 2:
            if coordinate % 2 and got[1]:
                required.discard("odd-coordinate value")
            if not got[1] and all(any(index in coords for coords in receipts) for index in span):
                required.discard("split value")


def check_register_image_vectors(vectors, bit_types):
    required = {"unaligned bits", "odd-coordinate value", "split value"}
    for vector in vectors:
        receipts = register_vector_receipts(vector, bit_types)
        if vector.get("bits", False) and any(min(coords) % 8 for coords in receipts):
            required.discard("unaligned bits")
        check_register_vector_reads(vector, receipts, required)
    if required:
        raise AssertionError("register image vectors missing coverage: " + ", ".join(sorted(required)))
