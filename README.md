# sigma-bot

Self-hosted YouTube-to-Discord auto-poster built with PowerShell and GitHub Actions. It polls a YouTube channel RSS feed every 5 minutes and posts new uploads to a Discord channel through the REST API, with no separate server required.

## How it works

- `autoposter.ps1` reads the configured YouTube RSS feed, compares video IDs against `state-autoposter.json`, and posts an embed (thumbnail, link, timestamp) for each unseen video.
- `.github/workflows/sigma-bot.yml` runs on a 5-minute cron schedule and commits updated state back to `state-autoposter.json` (keeping the last 100 video IDs).
- `.github/workflows/keepalive.yml` makes a monthly empty commit so GitHub does not disable scheduled workflows after 60 days of inactivity.

## Setup

1. Fork this repository.
2. Invite a Discord bot to your server with **Send Messages** and **Embed Links** permissions in the target channel.
3. Under **Settings -> Secrets and variables -> Actions**, add one **Secret**:
   - `DISCORD_TOKEN`: your Discord bot token.
4. On the **Variables** tab, add the configuration below:

| Variable | Required | Description |
| --- | --- | --- |
| `YT_FEED_URL` | Yes | YouTube RSS URL: `https://www.youtube.com/feeds/videos.xml?channel_id=YOUR_CHANNEL_ID` |
| `POST_CHANNEL_ID` | Yes | Target Discord channel ID |
| `CHANNEL_NAME` | Yes | Display name shown in the embed author and footer |
| `CHANNEL_URL` | No | Link attached to the embed author name |
| `ROLE_ID` | No | Discord role ID to ping on each new video (omit to post without a ping) |
| `MESSAGE_TEXT` | No | Custom text above the embed (default: `:clapper: **New video just dropped!**`) |
| `EMBED_COLOR` | No | Decimal embed color integer (default: `15844367`) |

5. Reset `state-autoposter.json` to `{"seen":[]}`, or run `autoposter.ps1 -InitOnly` locally first so existing videos are not reposted.
6. Enable GitHub Actions in the **Actions** tab and optionally trigger `sigma-bot` manually once to confirm it works.

## Local switches

- `-InitOnly`: records current RSS video IDs in `state-autoposter.json` without posting to Discord.
- `-TestPost`: sends a sample announcement embed using your Discord settings.

## Notes

- The bot will always show as offline in Discord. It uses the Discord HTTP REST API directly and never opens a gateway connection.
- GitHub Actions cron schedules can run a few minutes late under load.

## License

[MIT](LICENSE)
