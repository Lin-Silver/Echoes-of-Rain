"""A local TCP server that accepts connections and never answers (for the
client-timeout path of the Round 14 real-model loop). Usage:
    python -I tools/hold_server.py [port=8799]"""
import socket, sys, threading

port = int(sys.argv[1]) if len(sys.argv) > 1 else 8799
srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind(("127.0.0.1", port))
srv.listen(16)
held = []
print("holding on 127.0.0.1:%d" % port, flush=True)
while True:
    c, _ = srv.accept()
    held.append(c)  # keep it open, read nothing back
