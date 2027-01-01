# sigma-bot

24/7 YouTube-to-Discord auto-poster for **chadflix's sigma server**, running free on GitHub Actions.

## What it does
- **autoposter.ps1** - checks the YouTube RSS feed of @realchadflix every 5 minutes. New video -> embed with thumbnail in Discord `#new-videos` + ping to the Notification Squad role.
- **keepalive.yml** - monthly empty commit so GitHub never auto-disables the schedule (60-day inactivity rule).

## Memory
`state-autoposter.json` tracks seen videos. The workflow commits it back after every run - that is how the bot remembers across runs. Do not delete it.

## Setup
1. Repo secret `DISCORD_TOKEN` = Discord bot token (Settings -> Secrets and variables -> Actions).
2. That's it. Schedules run automatically; you can also trigger manually via Actions -> sigma-bot -> Run workflow.

## Manual test switches
`autoposter.ps1` accepts `-TestPost` (post a sample message) and `-InitOnly` (mark current videos as seen without posting).

## Note
The Discord bot will always appear **offline** in the member list - it uses the REST API only and never opens a gateway connection. That is normal and does not affect functionality.

## License
[MIT](LICENSE)
