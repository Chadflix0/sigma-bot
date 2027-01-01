# Checks a YouTube RSS feed and posts new videos to a Discord channel via REST API.
# Configured through environment variables (see README.md).
param(
    [switch]$InitOnly,
    [switch]$TestPost
)

$ErrorActionPreference = 'Stop'

function Get-RequiredEnv([string]$Name) {
    $value = [Environment]::GetEnvironmentVariable($Name)
    if ([string]::IsNullOrWhiteSpace($value)) {
        throw "Missing required environment variable: $Name"
    }
    return $value.Trim()
}

$token = Get-RequiredEnv 'DISCORD_TOKEN'
$postChannelId = Get-RequiredEnv 'POST_CHANNEL_ID'
$channelName = Get-RequiredEnv 'CHANNEL_NAME'
$feedUrl = if (-not $TestPost) { Get-RequiredEnv 'YT_FEED_URL' } else { $env:YT_FEED_URL }
$roleId = if ($env:ROLE_ID) { $env:ROLE_ID.Trim() } else { '' }
$channelUrl = if ($env:CHANNEL_URL) { $env:CHANNEL_URL.Trim() } else { '' }
$messageText = if (-not [string]::IsNullOrWhiteSpace($env:MESSAGE_TEXT)) { $env:MESSAGE_TEXT.Trim() } else { ':clapper: **New video just dropped!**' }
$embedColor = 15844367
if (-not [string]::IsNullOrWhiteSpace($env:EMBED_COLOR)) {
    $parsedColor = 0
    if ([int]::TryParse($env:EMBED_COLOR.Trim(), [ref]$parsedColor)) {
        $embedColor = $parsedColor
    } else {
        throw "Invalid EMBED_COLOR '$($env:EMBED_COLOR)'. Use a decimal integer (for example: 15844367)."
    }
}

$statePath = Join-Path $PSScriptRoot 'state-autoposter.json'
$seen = @()
if (Test-Path $statePath) {
    $rawState = Get-Content $statePath -Raw
    if (-not [string]::IsNullOrWhiteSpace($rawState)) {
        $parsedState = $rawState | ConvertFrom-Json
        if ($null -ne $parsedState.seen) {
            $seen = @($parsedState.seen | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        }
    }
}

$headers = @{
    Authorization = "Bot $token"
    'User-Agent'  = 'DiscordBot (https://github.com/Chadflix0/sigma-bot, 1.0)'
    Accept        = 'application/json'
}

function Send-Video([string]$VideoId, [string]$Title, [string]$PublishedAt) {
    $content = if ($roleId) { "<@&$roleId> $messageText" } else { $messageText }
    $author = @{ name = $channelName }
    if ($channelUrl) { $author.url = $channelUrl }

    $embed = @{
        title     = $Title
        url       = "https://www.youtube.com/watch?v=$VideoId"
        color     = $embedColor
        timestamp = $PublishedAt
        author    = $author
        thumbnail = @{ url = "https://i.ytimg.com/vi/$VideoId/hqdefault.jpg" }
        footer    = @{ text = $channelName }
    }

    $body = @{
        content = $content
        embeds  = @($embed)
    } | ConvertTo-Json -Depth 6

    $uri = "https://discord.com/api/v10/channels/$postChannelId/messages"
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($body)
    Invoke-RestMethod -Method Post -Uri $uri -Headers $headers -ContentType 'application/json' -Body $bytes | Out-Null
}

function Get-Feed {
    $raw = (Invoke-WebRequest -Uri $feedUrl -Headers @{ 'User-Agent' = 'sigma-bot/1.0' } -UseBasicParsing -TimeoutSec 25).Content
    $entries = [regex]::Matches($raw, '<entry>.*?</entry>', 'Singleline')
    foreach ($entry in $entries) {
        $vid = [regex]::Match($entry.Value, '<yt:videoId>([^<]+)').Groups[1].Value.Trim()
        if ([string]::IsNullOrWhiteSpace($vid)) { continue }
        $title = [System.Net.WebUtility]::HtmlDecode([regex]::Match($entry.Value, '<title>([^<]+)').Groups[1].Value).Trim()
        $pub = [regex]::Match($entry.Value, '<published>([^<]+)').Groups[1].Value.Trim()
        [PSCustomObject]@{
            vid   = $vid
            title = $title
            pub   = $pub
        }
    }
}

function Save-State([string[]]$Ids) {
    $payload = [PSCustomObject]@{ seen = @($Ids | Select-Object -Last 100) }
    $payload | ConvertTo-Json | Set-Content -Path $statePath -Encoding UTF8
}

if ($TestPost) {
    $now = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
    Send-Video 'dQw4w9WgXcQ' '[TEST] Sample video announcement' $now
    Write-Output 'TEST POST SENT'
    exit
}

$videos = @(Get-Feed)
if ($videos.Count -eq 0) {
    Write-Output 'WARN: feed returned no entries'
    exit
}

if ($InitOnly) {
    Save-State @($videos | ForEach-Object { $_.vid })
    Write-Output "INIT: marked $($videos.Count) existing videos as seen (nothing posted)"
    exit
}

$newVideos = @($videos | Where-Object { $seen -notcontains $_.vid })
foreach ($video in $newVideos) {
    Send-Video $video.vid $video.title $video.pub
    Start-Sleep -Milliseconds 700
    Write-Output "POSTED: $($video.vid) - $($video.title)"
}

if ($newVideos.Count -gt 0) {
    $updated = @($seen) + @($newVideos | ForEach-Object { $_.vid })
    Save-State $updated
}

Write-Output "check done: $($newVideos.Count) new"
