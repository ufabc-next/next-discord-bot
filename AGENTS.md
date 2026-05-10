# AGENTS.md — next-discord-bot

## 1. Project Overview

Single-file Python AWS Lambda function serving as a Discord bot for the UFABC Next community server. Accepts Discord slash command interactions via HTTP webhook, verifies student RA against `ufabc-next-backend`, and grants a Discord role to verified students. One command: `/enviar_ra`.

---

## 2. Stack and Commands

| Tool | Version |
|---|---|
| Python | 3 |
| Runtime | AWS Lambda |
| requests | latest |
| PyNaCl | latest |

```bash
# Install
pip install -r requirements.txt

# No dev server — invoke lambda_handler() directly in tests
python -c "from BotNext import lambda_handler; lambda_handler({...}, None)"
```

---

## 3. Folder Structure

```
next-discord-bot/
├── BotNext.py          # Entire bot — Lambda entry point
├── requirements.txt    # requests + PyNaCl
└── .env.secret         # Encrypted env vars (git-secret, do not edit directly)
```

---

## 4. Code Patterns

### Lambda handler structure

```python
def lambda_handler(event, context):
    # 1. Verify Discord signature (REQUIRED — return 401 on failure)
    verify_discord_signature(event["headers"], event["body"])

    body = json.loads(event["body"])

    # 2. Handle Discord ping
    if body["type"] == 1:
        return json_response({"type": 1})

    # 3. Handle slash commands
    if body["type"] == 2 and body["data"]["name"] == "my_command":
        # ... handle command
        return interaction("Response text")

    return {"statusCode": 400}
```

### Adding a new slash command

```python
# In lambda_handler, add a new branch:
if body["type"] == 2 and body["data"]["name"] == "new_command":
    option_value = body["data"]["options"][0]["value"]
    user_id = body["member"]["user"]["id"]
    # ... logic
    return interaction("✅ Done.")
```

Then register the command in Discord Developer Portal or via Discord REST API.

### Response helpers

```python
# Ephemeral reply (visible only to invoking user)
return interaction("Message text")  # flags: 64 applied automatically

# Custom response
return json_response({"type": 4, "data": {"content": "text"}})
```

---

## 5. Database Access Rules

No database. Bot makes a single GET request per command:
```
GET {API_URL}{ra}
```
Response must have `{"active": true, "confirmed": true}` for access to be granted.

---

## 6. Test Requirements

No test framework configured. To test manually:

```python
from BotNext import lambda_handler

# Simulate a ping
event = {"headers": {...signed...}, "body": '{"type": 1}'}
result = lambda_handler(event, None)
assert result == {"statusCode": 200, "body": '{"type": 1}', ...}
```

Signature verification will fail without valid Ed25519 headers — mock or skip `verify_discord_signature` for unit tests.

---

## 7. Build and Pre-Commit Checklist

```bash
pip install -r requirements.txt   # verify dependencies install cleanly
```

No CI configured. Deploy by zipping and uploading to Lambda.

---

## 8. Environment Variables

| Variable | Purpose |
|---|---|
| `DISCORD_PUBLIC_KEY` | Ed25519 public key — verifies Discord webhook signatures |
| `API_URL` | Full URL prefix for backend student check (e.g., `https://api.v2.ufabcnext.com/public/`) |
| `DISCORD_BOT_TOKEN` | Discord bot token — used to assign roles via Discord REST API |

Set these as Lambda environment variables in AWS. The `.env.secret` file is git-secret-encrypted — decrypt with `git secret reveal`.

---

## 9. Absolute Rules

**NEVER:**
- Return a 200 without first calling `verify_discord_signature()` — Discord will reject unverified endpoints
- Log or return the `RA` value in responses — RA is personal student data; all responses are ephemeral
- Add persistent state or a database — Lambda is stateless by design
- Increase the `timeout=2` on the backend `requests.get()` — Discord requires response within 3 seconds

**ALWAYS:**
- Return `{"type": 1}` synchronously for Discord ping (type=1 interactions)
- Use `flags: 64` for all user-facing interaction responses (ephemeral)
- Validate both `active` AND `confirmed` before granting role
- Keep GUILD_ID and ROLE_ID as constants in source — they are not secrets

---

## 10. Critical Flows — Do Not Break

| Flow | Location | Risk |
|---|---|---|
| Ed25519 signature verification | `verify_discord_signature()` in `BotNext.py:54` | Discord drops the endpoint; bot stops working entirely |
| Ping handler | `lambda_handler` type==1 branch | Discord endpoint validation fails; cannot register as interactions URL |
| Role assignment | `add_role()` in `BotNext.py:68` | Students verified but never receive server role |
| Backend check | `requests.get(f"{API_URL}{ra}", timeout=2)` | Unverified users granted access if error handling breaks |

---

## 11. Ecosystem Context

| Repo | Relationship |
|---|---|
| `ufabc-next-backend` | Primary dependency — bot calls its `/public/*` endpoints to verify students |
| `ufabc-next-tf-modules` | Provisions the AWS Lambda + IAM roles that run this bot |
| `ufabc-next-web` / `ufabc-next-extension` | Create the user accounts this bot validates |

---

## 12. Contributing Workflow

1. This repo is extremely minimal — most changes are adding new slash commands
2. Edit `BotNext.py` only
3. Register new slash commands in Discord Developer Portal
4. Test locally by invoking `lambda_handler()` with mock events
5. Deploy: zip `BotNext.py` + `requirements.txt` packages + upload to AWS Lambda
6. Update Discord Interactions Endpoint URL if Lambda URL changes

**PR requirements:**
- All interaction responses must be ephemeral (flags: 64)
- Signature verification must remain the first operation in `lambda_handler`
- No new secrets hardcoded — use environment variables
