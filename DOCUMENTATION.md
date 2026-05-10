# next-discord-bot — Documentation

## 1. System Overview

### What this repo does and why it exists

`next-discord-bot` is a minimal Python AWS Lambda function that operates as a Discord bot for the UFABC Next community server. Its sole purpose is to verify that a Discord user is an active, confirmed UFABC Next student by checking their RA (student number) against the backend API, then granting them a Discord server role upon successful verification.

**Who uses it:**
- UFABC students who join the UFABC Next Discord server — they run `/enviar_ra <RA>` to gain access to the student-only role
- The Discord platform — sends webhook interactions to the Lambda endpoint

**Where it fits:**
The bot is a thin consumer of `ufabc-next-backend`'s public API. It is deployed as an AWS Lambda function exposed as an HTTP endpoint registered as a Discord Interactions endpoint.

### Tech stack

| Layer | Technology |
|---|---|
| Language | Python 3 |
| Runtime | AWS Lambda |
| Discord integration | Discord Interactions API (slash commands via HTTP webhook) |
| Signature verification | PyNaCl (Ed25519) |
| HTTP client | requests |

---

## 2. Architecture

### Folder structure

```
next-discord-bot/
├── BotNext.py          # Entire bot logic — Lambda handler
├── requirements.txt    # requests + PyNaCl
└── .env.secret         # Encrypted env vars (git-secret)
```

### Component overview

The entire bot is `BotNext.py`. It exports one function:

| Function | Purpose |
|---|---|
| `lambda_handler(event, context)` | AWS Lambda entry point — routes Discord interactions |
| `verify_discord_signature(headers, body)` | Ed25519 signature verification (required by Discord) |
| `add_role(user_id)` | Adds ROLE_ID to user in GUILD_ID via Discord REST API |
| `json_response(body)` | Formats a standard HTTP 200 JSON response |
| `interaction(message)` | Returns an ephemeral Discord interaction response (flags: 64) |

### Slash commands

| Command | Input | Behavior |
|---|---|---|
| `/enviar_ra` | `ra` (string) | Check RA against backend; add role if active + confirmed |

### Discord interaction types handled

| Type | Meaning | Response |
|---|---|---|
| `1` | Ping (Discord connectivity check) | `{"type": 1}` |
| `2` | Application command (slash command) | Ephemeral message with success/error |

### Fixed configuration (hardcoded in source)

| Constant | Value | Purpose |
|---|---|---|
| `GUILD_ID` | `"1219845424169353276"` | UFABC Next Discord server ID |
| `ROLE_ID` | `"1235047378327703562"` | Verified student role ID |
| `DISCORD_API` | `"https://discord.com/api/v10"` | Discord REST API base URL |

---

## 3. Data Layer

No local database or persistent storage. The bot makes a single GET request to the backend API per command invocation. No caching.

---

## 4. API and Contracts

### Backend API call

The bot calls `{API_URL}{ra}` (GET) — the `API_URL` env var is expected to include the full path prefix, e.g. `https://api.v2.ufabcnext.com/public/students/`.

**Expected response shape:**
```json
{
  "active": true,
  "confirmed": true
}
```

A 200 response with `active: true` AND `confirmed: true` → role granted.
Any other status code or missing/false fields → access denied.

### Discord API call

`PUT https://discord.com/api/v10/guilds/{GUILD_ID}/members/{user_id}/roles/{ROLE_ID}`

Header: `Authorization: Bot {DISCORD_BOT_TOKEN}`

Used to assign the student role after successful RA verification.

---

## 5. Background Jobs / Workers

None. Lambda function is triggered on demand by Discord webhook POST requests.

---

## 6. Configuration

### Environment variables

| Variable | Purpose |
|---|---|
| `DISCORD_PUBLIC_KEY` | Ed25519 public key from Discord Developer Portal — used for signature verification |
| `API_URL` | Full URL prefix for backend student check (e.g. `https://api.v2.ufabcnext.com/public/`) |
| `DISCORD_BOT_TOKEN` | Discord bot token — used for Discord REST API calls (role assignment) |

Variables are stored encrypted in `.env.secret` (git-secret). Must be set as Lambda environment variables in AWS.

---

## 7. End-to-End Data Flow

```mermaid
sequenceDiagram
    participant USER as Discord User
    participant DISCORD as Discord Platform
    participant LAMBDA as Lambda (BotNext.py)
    participant BACKEND as api.v2.ufabcnext.com

    USER->>DISCORD: /enviar_ra 12345678
    DISCORD->>LAMBDA: POST (Ed25519-signed interaction)
    LAMBDA->>LAMBDA: verify_discord_signature()
    LAMBDA->>BACKEND: GET {API_URL}12345678
    BACKEND->>LAMBDA: {"active": true, "confirmed": true}
    LAMBDA->>DISCORD: PUT /guilds/{GUILD_ID}/members/{userId}/roles/{ROLE_ID}
    LAMBDA->>DISCORD: Return ephemeral "✅ RA verificado com sucesso!"
    DISCORD->>USER: Shows success message (visible only to user)
```

---

## 8. Technical Decisions

| Decision | Rationale |
|---|---|
| AWS Lambda (not a persistent bot) | Discord slash commands via HTTP Interactions endpoint don't require a persistent connection; Lambda is cheaper and simpler |
| PyNaCl for signature verification | Discord requires Ed25519 verification on every webhook — mandatory, not optional |
| Single-file design | Bot has exactly one command; no abstraction needed |
| Hardcoded GUILD_ID and ROLE_ID | These are fixed infrastructure IDs that don't change; not secrets |
| Ephemeral responses (flags: 64) | RA numbers are personal data — responses are visible only to the invoking user |
| `timeout=2` on backend request | Lambda must respond to Discord within 3 seconds; tight timeout ensures fast failure |

---

## 9. Contributor Guide

### Zero-to-running locally

```bash
# Prerequisites: Python 3, pip

# Install dependencies
pip install -r requirements.txt

# Set environment variables
export DISCORD_PUBLIC_KEY=<from Discord Developer Portal>
export API_URL=https://api.v2.ufabcnext.com/public/
export DISCORD_BOT_TOKEN=<bot token>

# No local server — test by invoking lambda_handler() directly with mock events
```

### Deploying

1. Zip `BotNext.py` + installed dependencies
2. Upload to AWS Lambda
3. Set env vars in Lambda configuration
4. Register Lambda endpoint URL as Discord app's Interactions Endpoint URL
5. Register `/enviar_ra` slash command via Discord API or Developer Portal

### Adding a new slash command

1. Register the command in Discord Developer Portal (or via API)
2. Add a new `elif body["data"]["name"] == "command_name":` branch in `lambda_handler`
3. Implement the handler logic inline or extract to a new function

---

## 10. Domain Glossary

| Term | Meaning |
|---|---|
| RA | Registro do Aluno — unique UFABC student number |
| Interaction | Discord's term for a slash command invocation sent as an HTTP webhook |
| Ephemeral | Discord message visible only to the user who triggered it (`flags: 64`) |
| Ed25519 | Digital signature scheme Discord uses to authenticate webhook payloads |
| Guild | Discord's term for a server |
| Role | Permission group in a Discord server — granted here to verified students |
| `active` + `confirmed` | Backend user status fields indicating the student has set up their UFABC Next account |
