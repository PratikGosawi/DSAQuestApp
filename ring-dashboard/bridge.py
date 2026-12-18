#!/usr/bin/env python3
"""Ring vitals bridge: Bluetooth LE ring -> SQLite + WebSocket -> live dashboard.

Usage:
  python bridge.py scan                      # find the ring's address
  python bridge.py explore <address>         # dump services + raw notifications
  python bridge.py run --address <address>   # stream vitals to the dashboard
  python bridge.py run --name FITTR          # ...or match by advertised name
  python bridge.py run --simulate            # fake data, no ring needed

Then open http://localhost:8765
"""
import argparse
import asyncio
import csv
import io
import json
import math
import random
import sqlite3
import time
from collections import deque
from pathlib import Path

from aiohttp import WSMsgType, web

import gatt

HERE = Path(__file__).parent
HISTORY_SECONDS = 6 * 3600


class Hub:
    """Fans readings out to dashboard clients and persists them."""

    def __init__(self, db_path: Path, simulated: bool):
        self.clients: set = set()
        self.rr = deque(maxlen=60)
        self.last_hrv = 0.0
        self.status = {"type": "status", "state": "starting", "device": None,
                       "battery": None, "simulated": simulated, "message": ""}
        self.db = sqlite3.connect(db_path)
        self.db.execute("CREATE TABLE IF NOT EXISTS readings (ts REAL, metric TEXT, value REAL)")
        self.db.execute("CREATE INDEX IF NOT EXISTS idx_ts ON readings(ts)")
        self.db.commit()

    async def broadcast(self, msg: dict):
        text = json.dumps(msg)
        for ws in list(self.clients):
            try:
                await ws.send_str(text)
            except Exception:
                self.clients.discard(ws)

    async def set_status(self, state: str, **kw):
        self.status.update(state=state, **kw)
        print(f"[status] {state} {kw.get('message', '')}".rstrip())
        await self.broadcast(self.status)

    async def ingest(self, values: dict, ts: float | None = None):
        ts = ts or time.time()
        for metric, value in values.items():
            if metric == "rr":
                self.rr.extend(value)
                await self._maybe_hrv(ts)
            elif metric == "battery":
                self.status["battery"] = value
                await self.broadcast(self.status)
            else:
                await self.publish(metric, value, ts)

    async def _maybe_hrv(self, ts: float):
        # RMSSD over the last ~60 beats, emitted at most every 5 s.
        if len(self.rr) < 20 or ts - self.last_hrv < 5:
            return
        rr = [x for x in self.rr if 300 <= x <= 2000]  # drop artefacts
        diffs = [(b - a) ** 2 for a, b in zip(rr, rr[1:])]
        if len(diffs) >= 10:
            self.last_hrv = ts
            await self.publish("hrv", round(math.sqrt(sum(diffs) / len(diffs)), 1), ts)

    async def publish(self, metric: str, value: float, ts: float):
        self.db.execute("INSERT INTO readings VALUES (?, ?, ?)", (ts, metric, value))
        self.db.commit()
        await self.broadcast({"type": "reading", "metric": metric, "value": value, "ts": ts})

    def history(self, seconds: float):
        cur = self.db.execute("SELECT ts, metric, value FROM readings WHERE ts >= ? ORDER BY ts",
                              (time.time() - seconds,))
        return cur.fetchall()


# --------------------------------------------------------------------- sources

async def run_simulator(hub: Hub):
    await hub.set_status("connected", device="Simulated ring", message="Simulated data")
    hub.status["battery"] = 87
    t0, hr = time.time(), 68.0
    last_spo2 = last_temp = 0.0
    while True:
        now = time.time()
        hr += (68 + 8 * math.sin((now - t0) / 300) - hr) * 0.1 + random.gauss(0, 1.2)
        rr = [60000 / hr + random.gauss(0, 35) for _ in range(2)]
        await hub.ingest({"hr": round(hr), "rr": rr}, now)
        if now - last_spo2 >= 15:
            last_spo2 = now
            await hub.ingest({"spo2": round(random.uniform(95.5, 99), 1)}, now)
        if now - last_temp >= 30:
            last_temp = now
            await hub.ingest({"temp": round(34.2 + 0.4 * math.sin((now - t0) / 900)
                                            + random.gauss(0, 0.05), 2)}, now)
        await asyncio.sleep(1)


async def find_device(address: str | None, name: str | None):
    from bleak import BleakScanner
    if address:
        return await BleakScanner.find_device_by_address(address, timeout=15)
    needle = (name or "").lower()
    return await BleakScanner.find_device_by_filter(
        lambda d, adv: needle in (d.name or adv.local_name or "").lower(), timeout=15)


async def run_ble(hub: Hub, address: str | None, name: str | None):
    from bleak import BleakClient

    while True:
        try:
            await hub.set_status("scanning", message="Looking for the ring...")
            device = await find_device(address, name)
            if device is None:
                await hub.set_status("not-found", message="Ring not found. Is it nearby and "
                                     "disconnected from the phone app?")
                await asyncio.sleep(10)
                continue

            await hub.set_status("connecting", device=device.name or device.address)
            lost = asyncio.Event()
            async with BleakClient(device, disconnected_callback=lambda _: lost.set()) as client:
                active = []
                for svc in client.services:
                    for char in svc.characteristics:
                        parser = gatt.PARSERS.get(char.uuid.lower())
                        if not parser:
                            continue
                        if "read" in char.properties:
                            try:
                                await hub.ingest(parser(bytes(await client.read_gatt_char(char))))
                            except Exception as e:
                                print(f"read {char.uuid} failed: {e}")
                        if {"notify", "indicate"} & set(char.properties):
                            def on_data(_, data, p=parser):
                                try:
                                    asyncio.ensure_future(hub.ingest(p(bytes(data))))
                                except Exception as e:
                                    print(f"decode {data.hex()} failed: {e}")
                            await client.start_notify(char, on_data)
                            active.append(char.uuid)

                for uuid, payload in gatt.START_COMMANDS:
                    await client.write_gatt_char(uuid, payload, response=True)

                if active:
                    await hub.set_status("connected", device=device.name or device.address,
                                         message=f"Streaming from {len(active)} characteristic(s)")
                else:
                    await hub.set_status("connected-no-vitals", device=device.name or device.address,
                                         message="Connected, but the ring exposes no standard vitals. "
                                                 "Run explore mode and add decoders to gatt.py.")
                await lost.wait()
            await hub.set_status("disconnected", message="Connection lost, reconnecting...")
        except Exception as e:
            await hub.set_status("error", message=str(e))
        await asyncio.sleep(5)


# ------------------------------------------------------------------ CLI tools

async def scan():
    from bleak import BleakScanner
    print("Scanning for 10 s...")
    found = await BleakScanner.discover(timeout=10, return_adv=True)
    for dev, adv in sorted(found.values(), key=lambda x: -x[1].rssi):
        print(f"{dev.address}  rssi={adv.rssi:4}  name={dev.name or adv.local_name or '-'}"
              f"  services={','.join(u[4:8] for u in adv.service_uuids) or '-'}")


async def explore(address: str, seconds: int):
    from bleak import BleakClient
    async with BleakClient(address) as client:
        print(f"Connected to {address}\n")
        notifiable = []
        for svc in client.services:
            print(f"SERVICE {svc.uuid}  {svc.description}")
            for char in svc.characteristics:
                line = f"  CHAR {char.uuid}  [{','.join(char.properties)}]  {char.description}"
                if "read" in char.properties:
                    try:
                        line += f"  value={bytes(await client.read_gatt_char(char)).hex()}"
                    except Exception as e:
                        line += f"  (read failed: {e})"
                print(line)
                if {"notify", "indicate"} & set(char.properties):
                    notifiable.append(char)
        print(f"\nSubscribing to {len(notifiable)} characteristic(s) for {seconds} s. "
              "Put a finger on the sensor / start a measurement in the ring's mode.\n")
        for char in notifiable:
            await client.start_notify(
                char, lambda c, d: print(f"{time.strftime('%H:%M:%S')}  {c.uuid}  {bytes(d).hex(' ')}"))
        await asyncio.sleep(seconds)


# ------------------------------------------------------------------ web server

def make_app(hub: Hub) -> web.Application:
    async def index(_):
        return web.FileResponse(HERE / "static" / "index.html")

    async def ws_handler(request):
        ws = web.WebSocketResponse(heartbeat=20)
        await ws.prepare(request)
        await ws.send_str(json.dumps(hub.status))
        await ws.send_str(json.dumps({"type": "history", "rows": hub.history(HISTORY_SECONDS)}))
        hub.clients.add(ws)
        try:
            async for msg in ws:
                if msg.type == WSMsgType.ERROR:
                    break
        finally:
            hub.clients.discard(ws)
        return ws

    async def export_csv(request):
        hours = float(request.query.get("hours", 24))
        buf = io.StringIO()
        w = csv.writer(buf)
        w.writerow(["timestamp", "metric", "value"])
        for ts, metric, value in hub.history(hours * 3600):
            w.writerow([time.strftime("%Y-%m-%dT%H:%M:%S", time.localtime(ts)), metric, value])
        return web.Response(text=buf.getvalue(), content_type="text/csv",
                            headers={"Content-Disposition": "attachment; filename=vitals.csv"})

    app = web.Application()
    app.add_routes([web.get("/", index), web.get("/ws", ws_handler),
                    web.get("/export.csv", export_csv)])
    return app


async def serve(args):
    hub = Hub(Path(args.db), simulated=args.simulate)
    runner = web.AppRunner(make_app(hub))
    await runner.setup()
    await web.TCPSite(runner, args.host, args.port).start()
    print(f"Dashboard: http://localhost:{args.port}")
    if args.simulate:
        await run_simulator(hub)
    else:
        await run_ble(hub, args.address, args.name)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("scan", help="list nearby BLE devices")
    ex = sub.add_parser("explore", help="dump GATT services and raw notifications")
    ex.add_argument("address")
    ex.add_argument("--seconds", type=int, default=120)
    run = sub.add_parser("run", help="stream vitals to the dashboard")
    src = run.add_mutually_exclusive_group(required=True)
    src.add_argument("--address", help="BLE address (or macOS UUID) of the ring")
    src.add_argument("--name", help="match the ring by part of its advertised name")
    src.add_argument("--simulate", action="store_true", help="generate fake vitals")
    run.add_argument("--host", default="127.0.0.1")
    run.add_argument("--port", type=int, default=8765)
    run.add_argument("--db", default=str(HERE / "vitals.db"))
    args = p.parse_args()

    try:
        if args.cmd == "scan":
            asyncio.run(scan())
        elif args.cmd == "explore":
            asyncio.run(explore(args.address, args.seconds))
        else:
            asyncio.run(serve(args))
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
