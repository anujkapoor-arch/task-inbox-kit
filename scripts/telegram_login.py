#!/usr/bin/env python3
"""One-time Telegram login. Prints a session string to paste into .env as TELEGRAM_SESSION_STRING.

    .venv/bin/python scripts/telegram_login.py

Needs TELEGRAM_API_ID and TELEGRAM_API_HASH in .env (create them at https://my.telegram.org > API development tools).
Telegram sends a login code to your Telegram app. The session string is a full login to your account: keep it secret.
"""
import asyncio
from pathlib import Path

from telethon import TelegramClient
from telethon.sessions import StringSession

env = {}
p = Path(__file__).resolve().parent.parent / ".env"
for line in p.read_text().splitlines() if p.exists() else []:
    if "=" in line and not line.lstrip().startswith("#"):
        k, v = line.split("=", 1)
        env[k.strip()] = v.strip().strip('"').strip("'")
if not env.get("TELEGRAM_API_ID") or not env.get("TELEGRAM_API_HASH"):
    raise SystemExit("Put TELEGRAM_API_ID and TELEGRAM_API_HASH in .env first.")


async def main():
    client = TelegramClient(StringSession(), int(env["TELEGRAM_API_ID"]), env["TELEGRAM_API_HASH"])
    await client.start()
    print("\nAdd this line to .env:\n")
    print("TELEGRAM_SESSION_STRING=" + client.session.save())
    await client.disconnect()

asyncio.run(main())
