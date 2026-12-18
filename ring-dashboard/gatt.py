"""Decoders for Bluetooth LE GATT characteristics that carry vitals.

Each parser takes the raw bytes of a notification/read and returns a dict of
metric -> value. Recognised metrics: hr (bpm), rr (list of RR intervals in ms),
spo2 (%), pulse (bpm), temp (deg C), battery (%).

Standard Bluetooth SIG characteristics are handled below. If your ring uses a
proprietary protocol (most smart rings do), run `python bridge.py explore <addr>`,
work out which characteristic carries which value, then add a parser to CUSTOM.
"""


def _uuid(short: str) -> str:
    return f"0000{short}-0000-1000-8000-00805f9b34fb"


HEART_RATE_MEASUREMENT = _uuid("2a37")
PLX_SPOT_CHECK = _uuid("2a5e")
PLX_CONTINUOUS = _uuid("2a5f")
TEMPERATURE_MEASUREMENT = _uuid("2a1c")
INTERMEDIATE_TEMPERATURE = _uuid("2a1e")
BATTERY_LEVEL = _uuid("2a19")


def _u16(data: bytes, i: int) -> int:
    return int.from_bytes(data[i:i + 2], "little")


def sfloat(raw: int):
    """IEEE-11073 16-bit SFLOAT -> float (None for NaN/NRes/inf)."""
    if raw in (0x07FF, 0x0800, 0x07FE, 0x0802, 0x0801):
        return None
    mantissa, exponent = raw & 0x0FFF, raw >> 12
    if mantissa >= 0x0800:
        mantissa -= 0x1000
    if exponent >= 0x8:
        exponent -= 0x10
    return mantissa * (10 ** exponent)


def float32(raw: int):
    """IEEE-11073 32-bit FLOAT -> float (None for special values)."""
    mantissa, exponent = raw & 0xFFFFFF, (raw >> 24) & 0xFF
    if mantissa in (0x7FFFFF, 0x800000, 0x7FFFFE, 0x800002, 0x800001):
        return None
    if mantissa >= 0x800000:
        mantissa -= 0x1000000
    if exponent >= 0x80:
        exponent -= 0x100
    return mantissa * (10 ** exponent)


def parse_heart_rate(data: bytes) -> dict:
    flags, i = data[0], 1
    if flags & 0x01:
        hr = _u16(data, i)
        i += 2
    else:
        hr = data[i]
        i += 1
    contact_supported, contact = flags & 0x04, flags & 0x02
    if flags & 0x08:  # energy expended field, skip
        i += 2
    rr = []
    if flags & 0x10:
        while i + 2 <= len(data):
            rr.append(_u16(data, i) * 1000 / 1024)
            i += 2
    out = {}
    if hr > 0 and not (contact_supported and not contact):
        out["hr"] = hr
    if rr:
        out["rr"] = rr
    return out


def parse_plx(data: bytes) -> dict:
    # Spot-check and continuous both start: flags, SpO2 (SFLOAT), PR (SFLOAT)
    out = {}
    spo2, pulse = sfloat(_u16(data, 1)), sfloat(_u16(data, 3))
    if spo2 is not None and 50 <= spo2 <= 100:
        out["spo2"] = round(spo2, 1)
    if pulse is not None and pulse > 0:
        out["pulse"] = round(pulse)
    return out


def parse_temperature(data: bytes) -> dict:
    value = float32(int.from_bytes(data[1:5], "little"))
    if value is None:
        return {}
    if data[0] & 0x01:  # Fahrenheit
        value = (value - 32) * 5 / 9
    return {"temp": round(value, 2)}


def parse_battery(data: bytes) -> dict:
    return {"battery": data[0]}


STANDARD = {
    HEART_RATE_MEASUREMENT: parse_heart_rate,
    PLX_CONTINUOUS: parse_plx,
    PLX_SPOT_CHECK: parse_plx,
    TEMPERATURE_MEASUREMENT: parse_temperature,
    INTERMEDIATE_TEMPERATURE: parse_temperature,
    BATTERY_LEVEL: parse_battery,
}

# Proprietary characteristics, filled in once you have reverse-engineered them.
# Example:
#   CUSTOM = {"6e40fff3-b5a3-f393-e0a9-e50e24dcca9e": lambda d: {"hr": d[3]}}
CUSTOM: dict = {}

# Commands some rings need before they start streaming (e.g. "start real-time HR").
# Entries: (characteristic uuid, bytes to write). Discover them with explore mode
# plus an HCI snoop log of the official app.
START_COMMANDS: list = []

PARSERS = {**STANDARD, **CUSTOM}
