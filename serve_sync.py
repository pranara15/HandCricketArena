from http.server import HTTPServer, BaseHTTPRequestHandler
import os

base_dir = r'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena'

class SyncHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/sync' or self.path == '/core':
            file_to_serve = 'sync_core_fixes.lua'
        elif self.path == '/all':
            file_to_serve = 'sync_recent_fixes.lua'
        else:
            file_to_serve = 'sync_core_fixes.lua'

        target_file = os.path.join(base_dir, file_to_serve)
        if os.path.exists(target_file):
            with open(target_file, 'r', encoding='utf-8') as f:
                content = f.read()
            self.send_response(200)
            self.send_header('Content-Type', 'text/plain; charset=utf-8')
            self.send_header('Access-Control-Allow-Origin', '*')
            self.end_headers()
            self.wfile.write(content.encode('utf-8'))
        else:
            self.send_response(404)
            self.end_headers()
            self.wfile.write(b'File not found')

    def log_message(self, format, *args):
        print(f"[SyncServer] {args[0]}")

if __name__ == '__main__':
    server = HTTPServer(('127.0.0.1', 8080), SyncHandler)
    print("Sync Server running on http://127.0.0.1:8080")
    print("Available endpoints: /sync (Core Fixes), /all (All 101 Fixes)")
    server.serve_forever()
