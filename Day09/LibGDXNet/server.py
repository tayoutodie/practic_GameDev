"""Tiny authoritative score service for the desktop JVM example, not a game server."""
import socketserver

class Handler(socketserver.StreamRequestHandler):
    def handle(self):
        self.request.settimeout(5)
        score = 0  # server state; cannot be set by client
        while line := self.rfile.readline(64):
            if line == b'GET\n' or line == b'GET\r\n':
                self.wfile.write(f'{score}\n'.encode())
            else:
                self.wfile.write(b'ERR\n')
            self.wfile.flush()

if __name__ == '__main__':
    with socketserver.ThreadingTCPServer(('127.0.0.1', 7778), Handler) as server:
        print('Score server 127.0.0.1:7778', flush=True)
        server.serve_forever()
