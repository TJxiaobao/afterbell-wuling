"""Run three local Godot clients through delayed UDP loopback connections."""

import argparse
import heapq
from pathlib import Path
import select
import socket
import subprocess
import tempfile
import time
from contextlib import ExitStack

PROJECT = Path(__file__).resolve().parents[1] / "AfterBell"
LOCAL = "127.0.0.1"


def run(godot, port, logs, stack):
    server = (LOCAL, port)
    processes = {}

    def launch(name, *args):
        log = stack.enter_context((logs / (name + ".txt")).open("w"))
        cmd = [godot, "--headless", "--path", str(PROJECT), "--log-file",
               str(logs / (name + ".log")), *args]
        proc = subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT)
        processes[name] = proc
        return proc

    try:
        flows = {}
        for idx in range(1, 4):
            sock = stack.enter_context(socket.socket(socket.AF_INET, socket.SOCK_DGRAM))
            sock.bind((LOCAL, port + idx))
            flows[sock] = [idx, 0 if idx == 1 else 0.03, None]
        host = launch("host", "--", "--server", "--port", str(port), "--pin", "473611")
        time.sleep(.8)
        clients = []
        queue = []
        start = time.monotonic()
        order = 0
        while time.monotonic() - start < 52:
            now = time.monotonic()
            elapsed = now - start
            if host.poll() is not None:
                raise RuntimeError("Server stopped")
            if len(clients) < 3 and elapsed >= len(clients) * .4:
                idx = len(clients) + 1
                clients.append(launch("player" + str(idx), "--script",
                                      "res://tests/network_latency.gd", "--",
                                      str(idx), str(port + idx)))
            while queue and queue[0][0] <= now:
                _, _, sock, dest, data = heapq.heappop(queue)
                sock.sendto(data, dest)
            wait = max(0, min(.01, queue[0][0] - now)) if queue else .01
            for sock in select.select(list(flows), [], [], wait)[0]:
                packet, sender = sock.recvfrom(65535)
                idx, delay, client = flows[sock]
                if sender == server:
                    dest = client
                    if idx == 3 and 4.5 < elapsed < 14 and (elapsed - 4.5) % 2.5 < .30:
                        continue
                else:
                    flows[sock][2] = sender  # A reconnect changes the client port.
                    dest = server
                if idx == 3 and 16 < elapsed < 26:
                    continue
                if dest is not None:
                    order += 1
                    heapq.heappush(queue, (time.monotonic() + delay, order, sock, dest, packet))
            if len(clients) == 3 and all(p.poll() is not None for p in clients):
                break
        else:
            raise RuntimeError("Timed out")
    finally:
        for p in processes.values():
            if p.poll() is None:
                p.terminate()
        for p in processes.values():
            try:
                p.wait(timeout=2)
            except subprocess.TimeoutExpired:
                p.kill()
                p.wait()
        for name in processes:
            log = (logs / (name + ".txt")).read_text(encoding="utf-8", errors="replace")
            print(log)
    for name, proc in processes.items():
        text = (logs / (name + ".txt")).read_text(encoding="utf-8", errors="replace")
        if "ERROR:" in text or "FAIL " in text or (name != "host" and
                (proc.returncode or "PASS network" not in text)):
            raise RuntimeError("Network check failed for " + name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--port", type=int, default=39875)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as folder, ExitStack() as resources:
        run(args.godot, args.port, Path(folder), resources)
