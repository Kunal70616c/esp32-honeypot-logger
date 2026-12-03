import socket
import time

HOST = "<ESP32_IP>"
PORT = 22
COMMAND = b"admin\r\n"

with socket.create_connection((HOST, PORT), timeout=3) as s:
    s.sendall(COMMAND)
    time.sleep(0.3)
    print(f"Sent {COMMAND!r} to {HOST}:{PORT}")
