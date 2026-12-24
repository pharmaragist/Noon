#!/usr/bin/env python3
"""Noon HTTP MCP server exposing all NpcHandler IPC routes at http://127.0.0.1:<port>/mcp."""

import json
import os
import re
import subprocess
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HOST = os.environ.get("NOON_MCP_HOST", "127.0.0.1")
PORT = int(os.environ.get("NOON_MCP_PORT", "47321"))
SHELL_ROOT = os.environ.get("NOON_SHELL_ROOT", str(Path.home() / ".config" / "noon"))

TARGET_RE = re.compile(r"^target (\S+)\s*$")
FN_RE = re.compile(r"^\s*function (\w+)\(([^)]*)\)")
DESC_RE = re.compile(r"^\s*//\*\s*(.+?)\s*$")


def load_descriptions():
    descs = {}
    root = Path(SHELL_ROOT)
    for p in root.rglob("*.qml"):
        try:
            text = p.read_text(errors="replace")
        except Exception:
            continue
        if "NpcHandler" not in text:
            continue
        pending = ""
        for line in text.splitlines():
            if m := DESC_RE.match(line):
                pending = m.group(1).strip()
            elif m := FN_RE.match(line):
                if pending:
                    descs.setdefault(m.group(1), pending)
                    pending = ""
            elif line.strip() and not line.strip().startswith("//"):
                pending = ""
    return descs


def discover_tools():
    descs = load_descriptions()
    try:
        res = subprocess.run(
            ["qs", "-p", SHELL_ROOT, "ipc", "show"],
            capture_output=True,
            text=True,
            timeout=5,
        )
        out = res.stdout if res.returncode == 0 else ""
    except Exception:
        out = ""

    tools, seen, target = [], set(), ""
    for line in out.splitlines():
        if m := TARGET_RE.match(line):
            target = m.group(1)
        elif target and (m := FN_RE.match(line)):
            fn = m.group(1)
            params = [
                p.split(":")[0].strip()
                for p in m.group(2).split(",")
                if p.split(":")[0].strip()
            ]
            name = f"{target}_{fn}"
            if name not in seen:
                seen.add(name)
                tools.append(
                    {
                        "name": name,
                        "target": target,
                        "function": fn,
                        "params": params,
                        "description": descs.get(fn, f"Noon IPC: {target} {fn}"),
                        "inputSchema": {
                            "type": "object",
                            "properties": {
                                p: {"type": "string", "description": p} for p in params
                            },
                        },
                    }
                )
    return tools


def call_tool(tool, args):
    argv = ["qs", "-p", SHELL_ROOT, "ipc", "call", tool["target"], tool["function"]]
    for p in tool["params"]:
        val = args.get(p, "") if isinstance(args, dict) else ""
        argv.append("" if val is None else str(val))
    try:
        res = subprocess.run(argv, capture_output=True, text=True, timeout=15)
        text = (res.stdout + res.stderr).strip()
        is_err = res.returncode != 0
        if is_err and not text:
            text = f"{tool['function']} exited {res.returncode}"
        return {"content": [{"type": "text", "text": text}], "isError": is_err}
    except Exception as exc:
        return {"content": [{"type": "text", "text": str(exc)}], "isError": True}


class McpHandler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        return

    def _send_json(self, code, payload):
        body = json.dumps(payload).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/health":
            self._send_json(200, {"ok": True, "url": f"http://{HOST}:{PORT}/mcp"})
        else:
            self._send_json(404, {"error": "not found"})

    def do_POST(self):
        if self.path != "/mcp":
            self._send_json(404, {"error": "not found"})
            return
        length = int(self.headers.get("Content-Length", "0"))
        try:
            req = json.loads(self.rfile.read(length) or b"{}")
        except Exception as exc:
            self._send_json(
                400,
                {"jsonrpc": "2.0", "id": None, "error": {"code": -32700, "message": str(exc)}},
            )
            return

        method = req.get("method", "")
        if "id" not in req:
            self.send_response(202)
            self.end_headers()
            return
        rid = req["id"]

        if method == "initialize":
            result = {
                "protocolVersion": "2025-03-26",
                "capabilities": {"tools": {}},
                "serverInfo": {"name": "noon-mcp", "version": "0.1.0"},
            }
            self._send_json(200, {"jsonrpc": "2.0", "id": rid, "result": result})
        elif method == "ping":
            self._send_json(200, {"jsonrpc": "2.0", "id": rid, "result": {}})
        elif method == "tools/list":
            public = [
                {k: t[k] for k in ("name", "description", "inputSchema")}
                for t in discover_tools()
            ]
            self._send_json(200, {"jsonrpc": "2.0", "id": rid, "result": {"tools": public}})
        elif method == "tools/call":
            params = req.get("params") or {}
            name = params.get("name", "")
            args = params.get("arguments") or {}
            tool = next((t for t in discover_tools() if t["name"] == name), None)
            if not tool:
                self._send_json(
                    200,
                    {
                        "jsonrpc": "2.0",
                        "id": rid,
                        "error": {"code": -32602, "message": f"unknown tool: {name}"},
                    },
                )
            else:
                self._send_json(
                    200, {"jsonrpc": "2.0", "id": rid, "result": call_tool(tool, args)}
                )
        else:
            self._send_json(
                200,
                {
                    "jsonrpc": "2.0",
                    "id": rid,
                    "error": {"code": -32601, "message": f"method not found: {method}"},
                },
            )


def main():
    import fcntl
    runtime_dir = os.environ.get("XDG_RUNTIME_DIR") or "/tmp"
    lock_path = Path(runtime_dir) / "noon-mcp.pid"
    lock_file = open(lock_path, "a+")
    try:
        fcntl.flock(lock_file.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        print("Noon MCP already running", flush=True)
        return
    lock_file.seek(0)
    lock_file.truncate()
    lock_file.write(f"{os.getpid()}\n")
    lock_file.flush()

    server = ThreadingHTTPServer((HOST, PORT), McpHandler)
    print(f"Noon MCP listening on http://{HOST}:{PORT}/mcp (root={SHELL_ROOT})", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        lock_file.close()


if __name__ == "__main__":
    main()
