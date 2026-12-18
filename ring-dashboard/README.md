# Ring vitals dashboard

Streams vitals from a Bluetooth LE smart ring to a live browser dashboard:
heart rate, HRV (RMSSD, computed from beat-to-beat intervals), blood oxygen,
skin temperature and battery. Readings are stored in `vitals.db` (SQLite) and
can be exported as CSV.

```
ring --BLE--> bridge.py (your laptop) --WebSocket--> http://localhost:8765
                   └── vitals.db
```

## Setup (on your own computer, with Bluetooth)

```bash
cd ring-dashboard
python3 -m venv .venv && source .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install -r requirements.txt
```

Works on macOS, Windows and Linux (BlueZ). On macOS, give your terminal
Bluetooth permission the first time it asks.

## 1. Try it without the ring

```bash
python bridge.py run --simulate
```

Open http://localhost:8765. A yellow "Simulated data" badge shows that the
values are fake.

## 2. Find the ring

Most rings accept only **one** Bluetooth connection at a time. Close the Fittr
app (force-stop it) or turn off Bluetooth on your phone first.

```bash
python bridge.py scan
```

Note the address of your ring (on macOS it's a UUID instead of a MAC address).

## 3. See what the ring exposes

```bash
python bridge.py explore <address>
```

This prints every service and characteristic, then logs raw notifications for
2 minutes. Look for:

- `00002a37-…` **Heart Rate Measurement**: standard, decoded automatically
- `00002a5f-…` / `00002a5e-…` **Pulse oximeter**: standard, decoded automatically
- `00002a1c-…` **Temperature**: standard, decoded automatically
- Anything else with `notify`: a **proprietary** channel (very common on rings)

## 4. Stream

```bash
python bridge.py run --address <address>
# or: python bridge.py run --name FITTR
```

The bridge reconnects on its own if the ring drops off.

## If the ring only speaks a proprietary protocol

The dashboard shows "Connected, no vitals". To decode the ring:

1. On Android, turn on **Developer options → Enable Bluetooth HCI snoop log**,
   use the Fittr app to take a live HR / SpO2 reading, then pull the log
   (`adb bugreport`) and open `btsnoop_hci.log` in Wireshark (filter `btatt`).
2. Find the **write** that starts a measurement and the **notifications** that
   follow. Match the bytes to the values the app shows.
3. Add them to `gatt.py`:
   ```python
   CUSTOM = {"<notify-uuid>": lambda d: {"hr": d[3]}}
   START_COMMANDS = [("<write-uuid>", bytes.fromhex("aa0101"))]
   ```

Only do this on a ring you own. Writing unknown commands to a device can
misbehave, so stick to commands you have seen the official app send.

## About "continuous"

Most rings don't sample every vital continuously, to save battery. Heart rate
can usually stream in real time once a live-measurement mode is started.
SpO2, temperature and HRV are often periodic or only measured overnight. The
dashboard plots whatever arrives and breaks the line across gaps.
