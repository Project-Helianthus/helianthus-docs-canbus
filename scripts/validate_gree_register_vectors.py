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


def register_read(receipts, coordinate, width):
    span = range(coordinate, coordinate + width)
    for receipt, coords in reversed(list(enumerate(receipts, 1))):
        if all(index in coords for index in span):
            return bytes(coords[index] for index in span).hex(), receipt
    return "", 0


def check_register_image_vectors(vectors):
    for vector in vectors:
        receipts = [register_coordinates(frame, vector.get("bits", False)) for frame in vector["frames"]]
        for read in vector["reads"]:
            got = register_read(receipts, read["coordinate"], read["width"])
            want = read["raw"], read["receipt"]
            if got != want:
                raise AssertionError(
                    f"register image vector {vector['name']} at {read['coordinate']}: "
                    f"expected {want}, got {got}"
                )
