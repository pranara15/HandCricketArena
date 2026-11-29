import subprocess
import json
import time

def run():
    p = subprocess.Popen(
        ["python", r"C:\Users\Pranav Ram\AppData\Local\Roblox\roblox_mcp_proxy.py"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        bufsize=1
    )

    def send(msg):
        line = json.dumps(msg) + "\n"
        p.stdin.write(line)
        p.stdin.flush()

    def recv():
        return p.stdout.readline()

    # Step 1: initialize
    init_req = {
        "jsonrpc": "2.0",
        "id": 1,
        "method": "initialize",
        "params": {
            "protocolVersion": "2024-11-05",
            "capabilities": {},
            "clientInfo": {"name": "test", "version": "1.0"}
        }
    }
    send(init_req)
    res1 = recv()
    print("Init response:", res1)

    # Step 2: initialized notification
    send({
        "jsonrpc": "2.0",
        "method": "notifications/initialized"
    })

    # Step 3: list_roblox_studios
    send({
        "jsonrpc": "2.0",
        "id": 2,
        "method": "tools/call",
        "params": {
            "name": "list_roblox_studios",
            "arguments": {}
        }
    })
    res2 = recv()
    print("Studios response:", res2)

    p.terminate()

if __name__ == "__main__":
    run()
