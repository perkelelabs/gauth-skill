# gauth-skill

A self-contained [Agent Skill](https://agentskills.io) that drives Google Cloud Console via [`web3`](https://github.com/matti/web3) to provision one permanent Google OAuth 2.0 Desktop client (`GAuth`) for all of your CLI tools, scripts, and agents.

## Why

Setting up Google OAuth by hand sucks:

- Creating a GCP project, clicking through Google Auth Platform onboarding, discovering that **Publish app** stays disabled until Branding has a homepage URL, privacy policy URL, and authorized domain, and hitting trademark rejections if your app name contains `Google`.
- Losing the one-time `client_secret` popup, enabling a dozen APIs one by one, and getting burned by the silent 7-day `Testing` mode `invalid_grant` refresh-token expiry trap.

And built-in connectors or single-account setups lock you into **one Gmail account inside one app**. With one shared `External + In production` `GAuth` client stored at `${XDG_CONFIG_HOME:-$HOME/.config}/google-oauth/client_secrets.json`, **every** agent and tool you use (Claude Code, Codex, Antigravity, MCP servers, `mailbox`, `unlost`, `youtubeuploader`, and your own scripts) works across **all** of your personal `@gmail.com` and Google Workspace accounts (up to 100 lifetime users) with permanent refresh tokens and no Google verification or CASA audit. Each tool still requests only the scopes it needs and keeps its own tokens separate.

## What it does

- Creates a clean Google Cloud project (`gauth`) without touching existing projects.
- Configures Google Auth Platform with App name `GAuth` (avoiding Google's trademark rejection rules) and publishes **External + In production** so refresh tokens never expire after 7 days (`invalid_grant`), with zero verification or CASA audit required under the 100-user cap.
- Falls back cleanly to **Personal mode** (`/auth/overview/personal`) when a user has no domain for Branding and only needs a single `@gmail.com` account.
- Saves standard `{"installed": {...}}` credentials atomically to the XDG path:

  ```text
  ${XDG_CONFIG_HOME:-$HOME/.config}/google-oauth/client_secrets.json
  ```

  with directory mode `0700`, file mode `0600`, and `GOOGLE_OAUTH_CLIENT_SECRETS` override support.
- Enables all 11 free personal Google OAuth APIs in one shot: Gmail, Calendar, Drive, Docs, Sheets, Slides, Forms, Tasks, People, YouTube Data v3, and YouTube Analytics.
- Verifies everything live without printing raw secrets or tokens: local schema and permissions, live `client_id` + `client_secret` token-endpoint probe, Cloud Console status, and a full PKCE `openid email` round-trip confirming `refresh_token_expires_in` is absent (permanent token), `userinfo`, token refresh, and safe revocation (`SKIP_REVOKE=1` supported).

## Prerequisites

- [`web3`](https://github.com/matti/web3) browser CLI
- `python3`

## Install

```bash
npx skills add perkelelabs/gauth-skill
```

Or clone and symlink locally (installs to `~/.agents/skills/gauth`, plus `~/.claude/skills/gauth` if `~/.claude` exists):

```bash
git clone https://github.com/perkelelabs/gauth-skill.git
cd gauth-skill
./install.sh
```

Invoke the skill inside your agent with `/gauth`.

To remove local symlinks:

```bash
./uninstall.sh
```

## Using the generated `client_secrets.json`

Every tool keeps its own OAuth token store and requests only the scopes it needs; all tools share the single `client_secrets.json`:

- **Python (`google-auth-oauthlib`):**
  ```python
  import os
  from google_auth_oauthlib.flow import InstalledAppFlow

  path = os.environ.get(
      "GOOGLE_OAUTH_CLIENT_SECRETS",
      os.path.join(
          os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"),
          "google-oauth",
          "client_secrets.json",
      ),
  )
  flow = InstalledAppFlow.from_client_secrets_file(path, SCOPES)
  ```
- **Go (`golang.org/x/oauth2/google`):** `google.ConfigFromJSON(data, scopes...)`
- **`youtubeuploader`:** `youtubeuploader -secrets ~/.config/google-oauth/client_secrets.json -cache ~/.config/google-oauth/youtubeuploader-token.json ...`
- **`mailbox` / `unlost`:** automatically read `${XDG_CONFIG_HOME:-$HOME/.config}/google-oauth/client_secrets.json` (or `GOOGLE_OAUTH_CLIENT_SECRETS`).

## Mode summary

| Mode | Accounts | Refresh token lifetime | Warning screen | Verification |
| :--- | :--- | :--- | :--- | :--- |
| **External + In production (unverified)** | Any Google / Workspace account (up to 100 lifetime users) | Permanent | Once per account (`Advanced -> Go to GAuth (unsafe)`) | None |
| **Personal mode** | Creator account only | Permanent | None | None |
| **Workspace Internal** | Same Workspace org only | Permanent | None | None |
| **External + Testing** *(avoid)* | Manually listed test users only | 7 days (`invalid_grant`) | Yes | N/A |

## Test

```bash
./test.sh
```

Validates shell syntax, zero em/en dashes, absence of personal secrets/identifiers, `SKILL.md` frontmatter, compilation of every embedded Python snippet in `SKILL.md`, and `install.sh` / `uninstall.sh` inside an isolated temporary `HOME`.

## License

MIT
