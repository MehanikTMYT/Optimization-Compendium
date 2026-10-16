#!/usr/bin/env python3
"""Minimal Minecraft RCON client: rcon.py PORT PASSWORD CMD [CMD...]"""
import socket, struct, sys
def pkt(i, t, body):
    b = body.encode() + b"\x00\x00"
    return struct.pack("<iii", len(b) + 8, i, t) + b
def recv(s):
    n = struct.unpack("<i", s.recv(4))[0]
    data = b""
    while len(data) < n:
        data += s.recv(n - len(data))
    i, t = struct.unpack("<ii", data[:8])
    return i, data[8:-2].decode(errors="replace")
port, pw, cmds = int(sys.argv[1]), sys.argv[2], sys.argv[3:]
s = socket.create_connection(("127.0.0.1", port), timeout=30)
s.sendall(pkt(1, 3, pw)); i, _ = recv(s)
if i == -1: sys.exit("auth failed")
for n, c in enumerate(cmds, 2):
    s.sendall(pkt(n, 2, c)); _, out = recv(s)
    print("> " + c); print(out); print()
s.close()
