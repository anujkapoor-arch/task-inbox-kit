# Channel setup

Only set up the channels you turn on in `config.json`. Tokens go in `~/task-inbox/.env`.

## Gmail

There are no Gmail keys to create. The collector asks headless Claude Code to read your inbox through the Gmail connector on your claude.ai account.

1. On claude.ai go to Settings > Connectors and connect Gmail.
2. Make sure Claude Code is logged in with that same account (`claude`, then `/status`).
3. Test: `.venv/bin/python collector.py --dry-run --only gmail`

If the log says `Gmail tool is missing` or `tool not found`, the connector isn't reachable from Claude Code. Reconnect it on claude.ai and try again.

Change which mail is read with `gmail.query` in `config.json` (Gmail search syntax). The default skips promotions, social and forums.

## Slack

Task Inbox uses Slack search to find messages sent to you or mentioning you, so it needs a **user** token (`xoxp-`), not a bot token.

1. Go to https://api.slack.com/apps > **Create New App** > **From a manifest**, pick your workspace, and paste:
   ```yaml
   display_information:
     name: Task Inbox
   oauth_config:
     scopes:
       user:
         - search:read
         - users:read
         - users:read.email
   settings:
     org_deploy_enabled: false
     socket_mode_enabled: false
   ```
2. **Install to Workspace** and allow. If your workspace needs admin approval, the request goes to your admin.
3. Copy the **User OAuth Token** (starts with `xoxp-`) from OAuth & Permissions into `.env`:
   ```
   SLACK_USER_TOKEN=xoxp-...
   ```
4. Put your member ID in `config.json` as `me.slack_user_id` (Slack > your profile > ⋮ > Copy member ID).
5. Test: `.venv/bin/python collector.py --dry-run --only slack`

What the scopes are for: `search:read` finds messages to you, mentioning you, and from you (so it can see a thread you already answered). `users:read` and `users:read.email` turn user IDs into names and tell colleagues (your `work_domain`) apart from people outside.

## Telegram

1. Go to https://my.telegram.org > API development tools and create an app. Copy the **api_id** and **api_hash** into `.env`:
   ```
   TELEGRAM_API_ID=1234567
   TELEGRAM_API_HASH=abc123...
   ```
2. Log in once:
   ```bash
   .venv/bin/python scripts/telegram_login.py
   ```
   Telegram sends a code to your Telegram app. The script prints a line `TELEGRAM_SESSION_STRING=...`. Paste it into `.env`.
3. In `config.json` set `telegram.enabled` to `true` and list parts of your work group names in `group_name_patterns` (case doesn't matter, `"acme"` matches "Acme x Northpeak"). DMs are off unless you set `include_dms` or list names in `dm_allow`.
4. Test: `.venv/bin/python collector.py --dry-run --only telegram`

The session string is a full login to your Telegram account. Keep it secret. You can end it any time in Telegram > Settings > Devices.

## WhatsApp (optional)

**Read this first.** WhatsApp has no official API for personal accounts. This route uses [lharries/whatsapp-mcp](https://github.com/lharries/whatsapp-mcp), which runs an unofficial client (whatsmeow) linked to your account like WhatsApp Web. WhatsApp can restrict numbers that use unofficial clients. Use it at your own risk.

1. Follow the whatsapp-mcp README to build and run its `whatsapp-bridge` (needs Go), and scan the QR code with your phone. The bridge has to keep running for new messages to arrive.
2. Task Inbox only reads the bridge's local SQLite files. It never sends anything. Point `whatsapp.store_dir` in `config.json` at the bridge's `store` folder (default `~/whatsapp-mcp/whatsapp-bridge/store`).
3. Set `whatsapp.enabled` to `true` and list parts of your work group names in `group_name_patterns`.
4. DMs: with `"dm_rule": "work_group_members"` a DM is read only if the sender is also in one of those work groups. Add numbers to `dm_allow` or `dm_block` to override.
5. Test: `.venv/bin/python collector.py --dry-run --only whatsapp`

## Troubleshooting

| Log line | Fix |
|---|---|
| `OAuth session expired` / `authentication` | Run `claude` in Terminal and log in again |
| `no SLACK_USER_TOKEN` | Add the `xoxp-` token to `.env` |
| `slack search.messages: missing_scope` | Add the scopes above and reinstall the Slack app |
| `missing TELEGRAM_...` | Fill in `.env`, run `scripts/telegram_login.py` |
| `telegram session expired` | Run `scripts/telegram_login.py` again |
| `no WhatsApp bridge database` | Start the bridge, or fix `whatsapp.store_dir` |
| `another run is in progress` | A scan is still running. Normal |
