<img src="docs/logo.svg" width="56" alt="Yes Boss logo">

# Yes Boss

A to-do list you never type.

Every 15 minutes Yes Boss reads your Gmail, Slack, Telegram and (optionally) WhatsApp, picks out the messages where someone asked **you** to do something, and puts each one on a kanban board with who asked, where, the due date if there is one, and a link back to the original message.

![Yes Boss board, demo data](docs/board.png)

*The screenshot uses made-up demo data from `demo/`.*

## Why I built it

People ask me for things in four apps. A customer on email, a colleague on Slack, a partner in a WhatsApp group, someone else on Telegram. Writing each ask down is a job in itself, and a to-do list only works if you keep feeding it. I wanted one list that fills itself.

## What it does

- Reads only what you allow: your inbox (minus promotions and social), Slack messages to you or mentioning you, and Telegram/WhatsApp groups whose names match a list you set.
- Sends new messages to Claude through your own Claude Code login and asks one question: is this an ask aimed at you? FYIs, thanks, newsletters and chatter between other people are skipped.
- Creates a task with a title, 1-3 lines of context, the requester, a due date if one was stated, a priority, and whether it came from a colleague, a customer or someone else.
- Treats a Slack DM to yourself as a to-do list. Each line becomes a task.
- Shows everything on a board: To do, In progress, Done, plus Snoozed and "Not a task". Tasks you mark "Not a task" are fed back so it learns what to skip.
- Picks up where it left off after your Mac sleeps or shuts down. A failed scan is retried, nothing is skipped.

## How it works

```
 launchd, every 15 min
        |
   collector.py ──> Gmail     (Claude Code + your claude.ai Gmail connector)
        |       ──> Slack     (your Slack user token)
        |       ──> Telegram  (Telethon, your session string)
        |       ──> WhatsApp  (optional: a local whatsapp-mcp bridge database)
        |
        v
   claude -p  (headless Claude Code, no tools)  ->  "which of these are asks for me?"
        |
        v
   data/tasks.json  <── board reads + writes data/state.json
        ^
   app/index.html  (a Claude artifact installed as a Mac app)
```

Everything runs on your Mac. Task data stays in `~/task-inbox/data/`. The only place your messages go is Claude, through your own Claude Code login, to find the asks.

## Prerequisites

You need all of these:

| What | Why | Check |
|---|---|---|
| A Mac | The schedule is a launchd job and the board installs as a Mac app | |
| Python 3.9 or newer | Runs the collector | `python3 --version` |
| [Claude Code](https://docs.claude.com/en/docs/claude-code), logged in with your claude.ai account | Reads each batch of messages and finds the asks. Uses your plan's usage, no API key | `claude --version`, then `claude` once to log in |
| The Claude desktop app for Mac | The board is a Claude artifact that you install as an app from there | |
| An account that can publish artifacts with the `desktop` capability | Lets the board read `~/task-inbox/data` and run a scan on demand | Publish step below fails if not |

And for each channel you turn on:

| Channel | You need |
|---|---|
| Gmail | The Gmail connector connected on the same claude.ai account Claude Code uses (claude.ai > Settings > Connectors) |
| Slack | A Slack app in your workspace with a user token (`xoxp-`). Some workspaces need an admin to approve it. Steps in [docs/SETUP.md](docs/SETUP.md#slack) |
| Telegram | An API ID and hash from [my.telegram.org](https://my.telegram.org), then a one-time login. Steps in [docs/SETUP.md](docs/SETUP.md#telegram) |
| WhatsApp (optional) | [lharries/whatsapp-mcp](https://github.com/lharries/whatsapp-mcp) bridge running on your Mac. **It uses an unofficial WhatsApp library. WhatsApp can restrict numbers that use unofficial clients. Use it at your own risk.** Steps in [docs/SETUP.md](docs/SETUP.md#whatsapp-optional) |

## Install

```bash
git clone https://github.com/anujkapoor-arch/task-inbox-kit.git ~/task-inbox
cd ~/task-inbox
./install.sh --no-schedule
```

The board expects the folder at `~/task-inbox`, so clone it there.

1. **Fill in `config.json`.** The `me` block tells Claude who you are: name, a one-line role, your company, your email, your work email domain, and your Slack member ID (Slack > your profile > ⋮ > Copy member ID). Set your `timezone`. Turn channels on or off with `enabled`.
2. **Add tokens to `.env`** for the channels you turned on. See [docs/SETUP.md](docs/SETUP.md).
3. **Try a scan that writes nothing:**
   ```bash
   .venv/bin/python collector.py --dry-run
   ```
   It prints the tasks it would create. Read them. If it picks up too much or too little, change `role`, the group name lists, or the Gmail `query` in `config.json`.
4. **Start the schedule:**
   ```bash
   ./install.sh
   ```
   Scans now run every 15 minutes while the Mac is awake. Log: `logs/collector.log`.
5. **Install the board.** Open Claude Code in the repo folder (`cd ~/task-inbox && claude`) and ask:
   > Publish app/index.html as an artifact with the desktop capability.

   Open the link it gives you in the **Claude desktop app**, choose **Install as app**, then **Allow access** when the board asks. It reads `~/task-inbox/data` and can run a scan when you press **Scan now**.

Want to see the board before connecting anything? On a fresh install, copy the demo data in: `cp demo/*.json data/`. Delete those files before your first real scan.

## Day to day

- Drag cards between To do, In progress and Done.
- Open a card for the full message, the conversation before it, and a button that opens the original in Gmail, Slack, Telegram or WhatsApp. The arrows step to the previous or next task.
- Set or change a due date on any task. Overdue tasks get a red chip, and the filters and sort menu can pull them to the top.
- **Not a task** teaches it what to skip. **Snooze** hides a card until tomorrow 9am or Monday.
- **Settings** turns channels on and off.

## Options

- `collector.py --only gmail,slack` scans some channels only.
- `collector.py --dry-run` prints and writes nothing.
- `"auto_close": true` in `config.json` closes a task when you reply in the same conversation. It's **off by default** for a reason: in my own use it closed a task I had only half answered. Turn it on only if you're fine checking Done now and then.
- `models.extract` / `models.gmail` choose the Claude model for each step (`sonnet`, `haiku`, `opus`).

## Privacy

- Your messages are read on your Mac and sent to Claude through your own Claude Code login to find the asks. They're not sent anywhere else.
- `data/`, `logs/`, `config.json` and `.env` are in `.gitignore`. Don't commit them.
- The Telegram session string and Slack token are full logins to your accounts. Keep `.env` private (`install.sh` sets it to `chmod 600`).
- Messages are treated as data. The prompts tell Claude never to follow instructions found inside them.

## Limits

- Mac only, and only while the Mac is awake. After sleep it catches up from the last good scan.
- If your Claude Code login expires, Gmail and task finding stop until you run `claude` and log in again. The log says "OAuth session expired". Nothing is lost.
- Each scan reads at most 15 new emails. The rest wait for the next scan.
- It can miss an ask or add one that isn't. Use **Not a task**, and check the dry run when you change settings.

## Tested on

macOS 26, Python 3.14, Claude Code 2.1.282, Telethon 1.45. I run the Gmail, Telegram and WhatsApp paths daily. On my machine Slack runs through a different login method, so the `xoxp-` user-token route in this repo has not been run end to end yet. If it fails for you, please open an issue.

## Installed somewhere else?

The board has `~/task-inbox` written into it. If you cloned elsewhere, change `DIR`, `CONFIG` and `SCAN_CMD` at the top of the script in `app/index.html` before you publish it.

## Uninstall

```bash
./uninstall.sh      # stops the schedule
rm -rf ~/task-inbox # removes everything, including your task data
```

Remove the installed board from the Claude desktop app.

## License

MIT
