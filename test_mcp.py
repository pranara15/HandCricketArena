import subprocess
import json

def main():
    p = subprocess.Popen(
        ["python", r"C:\Users\Pranav Ram\AppData\Local\Roblox\roblox_mcp_proxy.py"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True
    )
    req = {
        "jsonrpc": "2.0",
        "id": 1,
        "method": "tools/call",
        "params": {
            "name": "list_roblox_studios",
            "arguments": {}
        }
    }
    p.stdin.write(json.dumps(req) + "\n")
    p.stdin.flush()
    res = p.stdout.readline()
    print("Response:", res)
    p.terminate()

if __name__ == "__main__":
    main()
