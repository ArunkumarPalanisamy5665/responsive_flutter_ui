#!/usr/bin/env python3
"""A minimal MCP server over stdio, used as a test fixture.

This is a real, separate process speaking real JSON-RPC over real pipes, so
it exercises the parts an in-process fake cannot: process startup, stdio
framing, partial reads, and a server that writes a log line to stderr while
the protocol runs on stdout.

It is NOT a third-party implementation. Passing against it shows the client
is correct about the protocol as specified; it does not prove compatibility
with the quirks of any particular real-world server. See doc/ai-models.md.

Implements: initialize, notifications/initialized, tools/list (paginated),
tools/call, and a deliberately slow tool so timeouts can be tested.
"""
from __future__ import annotations

import json
import sys
import time

PROTOCOL = "2025-06-18"

TOOLS = [
    {
        "name": "echo",
        "description": "Returns whatever it is given.",
        "inputSchema": {
            "type": "object",
            "properties": {"text": {"type": "string"}},
            "required": ["text"],
        },
        "annotations": {"readOnlyHint": True},
    },
    {
        "name": "add",
        "description": "Adds two numbers.",
        "inputSchema": {
            "type": "object",
            "properties": {"a": {"type": "number"}, "b": {"type": "number"}},
            "required": ["a", "b"],
        },
        "annotations": {"readOnlyHint": True},
    },
    {
        "name": "slow",
        "description": "Sleeps, so a client timeout can be observed.",
        "inputSchema": {"type": "object", "properties": {}},
    },
    {
        "name": "explode",
        "description": "Always fails, so error handling can be observed.",
        "inputSchema": {"type": "object", "properties": {}},
    },
]

PAGE = 2  # Small, so pagination is actually exercised.


def send(payload: dict) -> None:
    sys.stdout.write(json.dumps(payload) + "\n")
    sys.stdout.flush()


def reply(rid, result) -> None:
    send({"jsonrpc": "2.0", "id": rid, "result": result})


def fail(rid, code, message) -> None:
    send({"jsonrpc": "2.0", "id": rid,
          "error": {"code": code, "message": message}})


def call_tool(rid, params) -> None:
    name = params.get("name")
    args = params.get("arguments") or {}
    if name == "echo":
        text = args.get("text")
        if not isinstance(text, str):
            fail(rid, -32602, '"text" must be a string')
            return
        reply(rid, {"content": [{"type": "text", "text": text}]})
    elif name == "add":
        try:
            total = float(args["a"]) + float(args["b"])
        except (KeyError, TypeError, ValueError):
            fail(rid, -32602, '"a" and "b" must be numbers')
            return
        reply(rid, {
            "content": [{"type": "text", "text": str(total)}],
            "structuredContent": {"sum": total},
        })
    elif name == "slow":
        time.sleep(30)
        reply(rid, {"content": [{"type": "text", "text": "finally"}]})
    elif name == "explode":
        reply(rid, {
            "content": [{"type": "text", "text": "the tool failed"}],
            "isError": True,
        })
    else:
        fail(rid, -32602, f'unknown tool "{name}"')


def main() -> int:
    # A real server logs. It goes to stderr, and a correct client keeps
    # reading stdout regardless.
    print("[mcp_test_server] ready", file=sys.stderr, flush=True)

    # readline(), not `for line in sys.stdin`: iterating a pipe uses a
    # read-ahead buffer, so the server sits waiting for more input before it
    # yields the request it already has, and the client times out.
    while True:
        raw = sys.stdin.readline()
        if not raw:
            break
        line = raw.strip()
        if not line:
            continue
        try:
            frame = json.loads(line)
        except json.JSONDecodeError:
            continue

        method = frame.get("method")
        rid = frame.get("id")
        params = frame.get("params") or {}

        if method == "initialize":
            reply(rid, {
                "protocolVersion": PROTOCOL,
                "capabilities": {"tools": {"listChanged": False}},
                "serverInfo": {"name": "magic-test-server", "version": "1.0"},
            })
        elif method == "notifications/initialized":
            continue
        elif method == "tools/list":
            cursor = params.get("cursor")
            start = int(cursor) if cursor else 0
            page = TOOLS[start:start + PAGE]
            nxt = start + PAGE
            result = {"tools": page}
            if nxt < len(TOOLS):
                result["nextCursor"] = str(nxt)
            reply(rid, result)
        elif method == "tools/call":
            call_tool(rid, params)
        elif rid is not None:
            fail(rid, -32601, f'unknown method "{method}"')
    return 0


if __name__ == "__main__":
    sys.exit(main())
