---
name: gauth
description: >-
  Provision permanent Google Cloud OAuth 2.0 Desktop credentials (GAuth) via
  web3: create a clean GCP project, publish External apps to In production to
  eliminate 7-day invalid_grant token expiry (or use Personal mode when no
  domain is available), save client_secrets.json atomically at the XDG path
  with 0700/0600 permissions, enable the full free personal Google API suite
  (Gmail, Calendar, Drive, Docs, Sheets, Slides, Forms, Tasks, People, YouTube,
  YouTube Analytics), and verify end-to-end with a secret-safe live OAuth
  check. Activate on /gauth, /google-oauth, setting up Google OAuth
  credentials, fixing invalid_grant 7-day expiry, or enabling Google APIs.
---

# GAuth (`/gauth`)

A portable, self-contained `web3` Agent Skill for provisioning one permanent Google OAuth 2.0 Desktop client (`GAuth`) that can be shared across CLI tools, scripts, and agents in any Google Cloud Console UI language (English, Finnish, etc.).

## Operating Contract

- **Act immediately without menus.** Inspect local state first, apply sensible defaults, open Google Cloud Console with `web3`, and execute. Ask at most one concise question only when genuinely blocked (such as needing a domain for Branding URLs).
- **Work in any UI language.** Read pages with `web3 extract text` or `web3 extract accessibility` (or `web3 page screenshot` when visual layout matters), and interact via semantic text or `web3 do click` / `web3 do fill` instead of brittle localized selectors.
- **Pass session variables inline on every `web3` call.** Shell exports do not persist across commands. Always prefix every call with `WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600` (600s prevents the browser from closing during 2FA).
- **Wait for Angular SPA rendering.** Google Cloud Console populates its main pane asynchronously after `web3 go` returns HTTP 200. Follow every navigation or submit with `web3 wait "text:..." --timeout 15000` (or `web3 wait network-idle`) before reading or clicking.
- **Never hang on login, 2FA, or CAPTCHA.** When Google asks for authentication or verification, run `WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 WEB3_NO_OPEN=1 web3 open novnc`, share the clickable viewer URL with a one-paragraph explanation of why a personal `@gmail.com` owner account is recommended, and stop until the user confirms sign-in is complete. Never attempt to bypass authentication or CAPTCHAs.
- **Never leak secrets or tokens.** Never print raw `client_secret`, authorization `code`, `access_token`, or `refresh_token` to stdout, logs, or chat. Always write `client_secrets.json` atomically with directory mode `0700` and file mode `0600`.
- **Never submit app verification.** When publishing an External app to `In production`, confirm the publish dialog only. Never click "Prepare for verification" or submit verification forms.
- **Never fabricate or borrow domains.** Never invent placeholder URLs or copy a domain from an unrelated GCP project.
- **Never hijack unrelated existing projects.** If Cloud Console auto-selects an existing project belonging to another app, leave it untouched and create a clean project (`gauth`) unless the user explicitly asks to reuse that project.
- **Protect active tokens during verification.** Google's `POST https://oauth2.googleapis.com/revoke` revokes all tokens issued for that `(Google account, client_id)` pair. Only revoke on a brand-new unused client; set `SKIP_REVOKE=1` when re-verifying a client already used by live tools.

## Step 1: Local Check & Defaults

### 1.1 Confirm `web3` is installed

```bash
command -v web3
```

If missing, direct the user to install `web3` (`https://github.com/matti/web3`) and stop.

### 1.2 Inspect existing client secrets (redacted)

Check any user-specified path, `GOOGLE_OAUTH_CLIENT_SECRETS`, `${XDG_CONFIG_HOME:-$HOME/.config}/google-oauth/client_secrets.json`, or `./client_secrets.json` without printing raw `client_secret`:

```bash
python3 -c '
import json, os, pathlib, stat, sys
xdg = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
env_path = os.environ.get("GOOGLE_OAUTH_CLIENT_SECRETS")
defaults = [p for p in [env_path, os.path.join(xdg, "google-oauth", "client_secrets.json"), "./client_secrets.json"] if p]
paths = sys.argv[1:] or defaults
for raw in paths:
    p = pathlib.Path(raw).expanduser()
    if not p.is_file():
        continue
    try:
        d = json.loads(p.read_text(encoding="utf-8"))
        s = d.get("installed") or d.get("web") or {}
        sec = str(s.get("client_secret") or "")
        red = f"{sec[:6]}****{sec[-4:]}" if len(sec) > 10 else ("****" if sec else "")
        print(json.dumps({
            "path": str(p),
            "type": "installed" if "installed" in d else ("web" if "web" in d else "unknown"),
            "project_id": s.get("project_id"),
            "client_id": s.get("client_id"),
            "client_secret_redacted": red,
            "mode": f"{stat.S_IMODE(p.stat().st_mode):04o}",
        }))
    except Exception as e:
        print(json.dumps({"path": str(p), "error": str(e)}))
'
```

### 1.3 Standard defaults

Unless the user explicitly requests otherwise:
- **Path:** `${XDG_CONFIG_HOME:-$HOME/.config}/google-oauth/client_secrets.json` (directory `0700`, file `0600`, override via `GOOGLE_OAUTH_CLIENT_SECRETS`). This follows the XDG Base Directory Specification and separates static app identity from per-tool refresh tokens and git repos.
- **Mode:** **External + In production (unverified)**. Works with any Google or Google Workspace account (up to 100 lifetime users), issues permanent refresh tokens, and needs no verification or CASA audit (one-time `Advanced -> Go to GAuth (unsafe)` click per account for sensitive scopes). Switch to **Personal mode** when the user has no domain for Branding or only wants a single consumer `@gmail.com` account with no warning screen.
- **Project name:** `gauth`
- **App name:** `GAuth` (never include Google trademarks such as `Google`, `Gmail`, `YouTube`, or `Drive`; Google Auth Platform rejects saving Branding when they appear).
- **OAuth client name:** `gauth-desktop` (type: **Desktop app**)
- **APIs (all 11 free personal Google OAuth APIs):**
  `gmail.googleapis.com,calendar-json.googleapis.com,drive.googleapis.com,docs.googleapis.com,sheets.googleapis.com,slides.googleapis.com,forms.googleapis.com,tasks.googleapis.com,people.googleapis.com,youtube.googleapis.com,youtubeanalytics.googleapis.com`

Why enable all 11 upfront? Enabling an API on a GCP project grants zero data access on its own: an app can only access what a user explicitly approves via OAuth scopes during sign-in. All 11 APIs are free without a billing account, and enabling them once prevents `403 accessNotConfigured` errors later when a new tool or script needs another Google service.

| Alias | API ID | Default |
| :--- | :--- | :--- |
| Gmail | `gmail.googleapis.com` | Yes |
| Calendar | `calendar-json.googleapis.com` | Yes |
| Drive | `drive.googleapis.com` | Yes |
| Docs | `docs.googleapis.com` | Yes |
| Sheets | `sheets.googleapis.com` | Yes |
| Slides | `slides.googleapis.com` | Yes |
| Forms | `forms.googleapis.com` | Yes |
| Tasks | `tasks.googleapis.com` | Yes |
| Contacts / People | `people.googleapis.com` | Yes |
| YouTube Data v3 | `youtube.googleapis.com` | Yes |
| YouTube Analytics | `youtubeanalytics.googleapis.com` | Yes |
| Photos Picker | `photospicker.googleapis.com` | Optional |

Intentionally omitted by default:
- `keep.googleapis.com`: Google Workspace Enterprise with service-account domain-wide delegation only.
- `photoslibrary.googleapis.com`: Library read scopes were removed in 2025 (use `photospicker.googleapis.com` when a tool explicitly needs user-picked photos).
- `fitness.googleapis.com`: Deprecated in favor of Android Health Connect.
- Google Cloud and Maps Platform APIs: Require an active billing account and can incur charges.

Quota notes:
- **YouTube Data API v3:** Unverified and personal projects can upload `unlisted` and `public` videos directly with a default bucket of 100 `videos.insert` calls/day (plus 100 `search.list`/day and 10,000 units/day for other calls). No audit is needed unless requesting higher quota.
- **Gmail API:** Works in Personal mode and unverified In production (up to 100 users) with 6,000 units/min per user without a CASA audit.

## Step 2: Open Google Cloud Console & Sign In

Check if an authenticated host browser is already exposed:

```bash
web3 attach list --json
```

If appropriate, attach via `web3 attach <port|url>`. Otherwise use the persistent `gauth` profile inline on every call:

```bash
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 go "https://console.cloud.google.com/auth/overview"
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 wait network-idle --timeout 15000 || true
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 status
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 extract text
```

- If an account chooser appears, select a consumer `@gmail.com` account unless the user specifically wants a company-only `Internal` app.
- If Google shows a sign-in, password, 2FA, or CAPTCHA page, open noVNC:

```bash
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 WEB3_NO_OPEN=1 web3 open novnc
```

Share the clickable viewer URL and briefly explain why a personal `@gmail.com` account is recommended:
- This login only determines who **owns** the Google Cloud project, not which accounts can authenticate using `client_secrets.json`.
- A personal `@gmail.com` account avoids Workspace admin blocks and keeps ownership if a work account ever closes.
- The resulting `External + In production` client still works later when logging into apps with work/Workspace accounts too.

Stop until the user confirms sign-in is complete.

## Step 3: Create Project, Configure Consent Screen & Publish

### Path A (Default): External + In production (unverified)

#### 3.1 Create a clean project (`gauth`)

Skip only when the user explicitly asked to reuse a specific `<PROJECT_ID>`.

```bash
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 go "https://console.cloud.google.com/projectcreate"
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 wait "text:Project name" --timeout 15000
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 extract text
```

Accept any Terms of Service prompt, enter project name `gauth`, click **Create**, wait for the creation notification, and record the exact generated `<PROJECT_ID>` (for example `gauth-123456`). Verify the project selector or `?project=<PROJECT_ID>` targets the new project before proceeding.

#### 3.2 Complete Auth Platform onboarding

```bash
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 go "https://console.cloud.google.com/auth/overview?project=<PROJECT_ID>"
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 wait "text:OAuth Overview" --timeout 15000
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 extract text
```

If onboarding ("Get started" or localized equivalent) appears:
- **App name:** `GAuth` (or the user's requested name; never include `Google`, `Gmail`, `YouTube`, or `Drive`).
- **User support email:** the signed-in Google account.
- **Audience:** **External**.
- **Contact email:** the signed-in Google account (press `Enter` to turn the email into a chip before advancing).
- Accept the User Data Policy checkbox and click **Create**. Wait for `"OAuth configuration created!"`.

#### 3.3 Configure Branding (if required) and publish to In production

```bash
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 go "https://console.cloud.google.com/auth/audience?project=<PROJECT_ID>"
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 wait "text:Publishing status" --timeout 15000
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 extract text
```

- If **Publish app** is enabled and status is **Testing**, click **Publish app** and confirm the dialog.
- If **Publish app** is disabled (`aria-disabled="true"`) with *"Valid app name, support email, homepage url, and privacy policy url are required for switching the app to external production mode"*:
  - If the user already provided a domain or URLs, use them.
  - Otherwise ask **one concise question** with two choices (never fabricate URLs and never borrow a domain from another project):
    1. Provide any domain you own or control (for example `example.org`). Google Search Console verification is **not** required just to save Branding and publish an unverified External app under the 100-user cap, though `localhost` and bare public suffixes such as `github.io` are rejected.
    2. If you have no domain and only need a single consumer `@gmail.com` account, switch to **Path B (Personal mode)** below, which requires no domain and shows no unverified-app warning.
  - Once you have `<DOMAIN>`, open Branding:

```bash
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 go "https://console.cloud.google.com/auth/branding?project=<PROJECT_ID>"
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 wait "text:App domain" --timeout 15000
```

  - Fill **Application home page** with `https://<DOMAIN>` and **Application privacy policy link** with `https://<DOMAIN>` (or the user's privacy URL).
  - Under **Authorized domains**, click **Add domain**, enter `<DOMAIN>`, and click **Save**. Wait for `"Branding changes saved!"` with zero errors.
  - Return to `https://console.cloud.google.com/auth/audience?project=<PROJECT_ID>`, wait for `text:Publishing status`, click **Publish app**, and confirm the publish dialog.
- **NEVER click "Prepare for verification" or submit any verification form.**
- Confirm Publishing status reads **In production** (or localized equivalent).
- Note: tokens issued previously while an app was in `Testing` still expire after 7 days; re-authenticate once after publishing to get permanent refresh tokens.

### Path B (No domain or single `@gmail.com` only): Personal mode

Permanently scoped to the single creator account, with permanent refresh tokens, no domain requirement, and no unverified-app warning (cannot be shared with other accounts or converted to External later):

```bash
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 go "https://console.cloud.google.com/auth/overview/personal"
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 wait network-idle --timeout 15000 || true
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 extract text
```

Accept the terms, choose **Desktop app**, create the client directly, and jump straight to Step 4's extractor.

## Step 4: Create Desktop OAuth Client & Save `client_secrets.json`

Skip navigation if Path B already shows the created-client dialog with `client_id` and `client_secret`.

```bash
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 go "https://console.cloud.google.com/auth/clients/create?project=<PROJECT_ID>"
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 wait "text:Application type" --timeout 15000
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 extract text
```

Choose **Desktop app**, enter name `gauth-desktop`, click **Create**, and wait for the `"OAuth client created"` dialog to render its fields.

> **Masked secret gotcha:** Google displays `client_secret` only once in the creation dialog. If the modal was dismissed before extraction, open the client details page and click **`+ Add secret`** to generate a readable secret before running the extractor below.

Extract `client_id` and `client_secret` and save standard `{"installed": {...}}` JSON atomically (parent dir `0700`, file `0600`) without printing the raw secret:

```bash
OUT_PATH="${GOOGLE_OAUTH_CLIENT_SECRETS:-${XDG_CONFIG_HOME:-$HOME/.config}/google-oauth/client_secrets.json}"
PROJECT_ID="<PROJECT_ID>"

WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 \
  web3 exec 'JSON.stringify({url: location.href, text: (document.body ? document.body.innerText : "") + "\n" + [...document.querySelectorAll("input,textarea")].map(e => e.value || "").join("\n")})' \
  | python3 -c '
import json, os, pathlib, re, stat, sys, tempfile
from urllib.parse import parse_qs, urlparse

out_path = pathlib.Path(sys.argv[1]).expanduser()
fallback_project = sys.argv[2].strip() if len(sys.argv) > 2 else ""

raw = sys.stdin.read().strip()
if not raw:
    raise SystemExit("ERROR: empty output from web3 exec")
data = json.loads(raw)
if isinstance(data, str):
    data = json.loads(data)
corpus = str(data.get("text") or "")
url = str(data.get("url") or "")

cid_m = re.search(r"\b\d+-[a-z0-9]+\.apps\.googleusercontent\.com\b", corpus, re.I)
sec_m = re.search(r"\bGOCSPX-[A-Za-z0-9_-]{10,}\b", corpus)
if not cid_m or not sec_m:
    raise SystemExit("ERROR: client_id or client_secret not found on page; ensure the created client dialog (or + Add secret view) is open")

project_id = (parse_qs(urlparse(url).query).get("project") or [""])[0].strip() or fallback_project
installed = {
    "client_id": cid_m.group(0),
    "client_secret": sec_m.group(0),
    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
    "token_uri": "https://oauth2.googleapis.com/token",
    "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
    "redirect_uris": ["http://localhost"],
}
if project_id:
    installed["project_id"] = project_id

payload = (json.dumps({"installed": installed}, indent=2) + "\n").encode("utf-8")
out_path.parent.mkdir(parents=True, exist_ok=True)
if out_path.parent.name == "google-oauth":
    os.chmod(out_path.parent, 0o700)
fd, tmp_name = tempfile.mkstemp(prefix=".tmp-client-secrets-", dir=str(out_path.parent))
try:
    os.fchmod(fd, 0o600)
    with os.fdopen(fd, "wb") as fh:
        fh.write(payload)
        fh.flush()
        os.fsync(fh.fileno())
    os.replace(tmp_name, out_path)
    os.chmod(out_path, 0o600)
except Exception:
    try:
        os.unlink(tmp_name)
    except OSError:
        pass
    raise

sec = sec_m.group(0)
print(json.dumps({
    "path": str(out_path),
    "project_id": project_id or None,
    "client_id": cid_m.group(0),
    "client_secret_redacted": f"{sec[:6]}****{sec[-4:]}",
    "mode": f"{stat.S_IMODE(out_path.stat().st_mode):04o}",
}, indent=2))
' "$OUT_PATH" "$PROJECT_ID"
```

## Step 5: Enable All 11 Free Personal APIs

Enable the full suite in one batch flow:

```bash
APIS="gmail.googleapis.com,calendar-json.googleapis.com,drive.googleapis.com,docs.googleapis.com,sheets.googleapis.com,slides.googleapis.com,forms.googleapis.com,tasks.googleapis.com,people.googleapis.com,youtube.googleapis.com,youtubeanalytics.googleapis.com"
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 go "https://console.cloud.google.com/flows/enableapi?apiid=${APIS}&project=<PROJECT_ID>"
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 wait "text:Next" --timeout 15000
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 extract text
```

Click **Next** -> **Enable** and wait for `"You have successfully enabled:"` listing all 11 APIs. If any single API fails in batch mode, enable it directly at `https://console.cloud.google.com/apis/library/<API_ID>?project=<PROJECT_ID>`.

## Step 6: Live End-to-End Verification (Secret-Safe)

Verify the credentials and project live before finishing. None of these commands print raw `client_secret`, authorization `code`, `access_token`, or `refresh_token`.

### 6.1 Local schema and permissions

```bash
python3 -c '
import json, pathlib, stat, sys
p = pathlib.Path(sys.argv[1]).expanduser()
d = json.loads(p.read_text(encoding="utf-8"))
s = d.get("installed") or {}
sec = str(s.get("client_secret") or "")
assert s.get("client_id"), "missing client_id"
assert sec.startswith("GOCSPX-"), "missing or unexpected client_secret prefix"
assert s.get("project_id"), "missing project_id"
assert stat.S_IMODE(p.stat().st_mode) == 0o600, f"expected file mode 0600, got {stat.S_IMODE(p.stat().st_mode):04o}"
if p.parent.name == "google-oauth":
    assert stat.S_IMODE(p.parent.stat().st_mode) == 0o700, f"expected dir mode 0700, got {stat.S_IMODE(p.parent.stat().st_mode):04o}"
print(json.dumps({
    "file_ok": True,
    "path": str(p),
    "project_id": s["project_id"],
    "client_id": s["client_id"],
    "client_secret_redacted": f"{sec[:6]}****{sec[-4:]}",
    "dir_mode": f"{stat.S_IMODE(p.parent.stat().st_mode):04o}",
    "file_mode": f"{stat.S_IMODE(p.stat().st_mode):04o}",
}, indent=2))
' "${GOOGLE_OAUTH_CLIENT_SECRETS:-${XDG_CONFIG_HOME:-$HOME/.config}/google-oauth/client_secrets.json}"
```

### 6.2 Live `client_id` + `client_secret` probe (no login needed)

Google returns HTTP `400` with `error == "invalid_grant"` when client authentication succeeds with a dummy code (`"invalid_client"` indicates invalid or mismatched credentials):

```bash
python3 -c '
import json, pathlib, sys, urllib.error, urllib.parse, urllib.request
s = json.loads(pathlib.Path(sys.argv[1]).expanduser().read_text(encoding="utf-8"))["installed"]
data = urllib.parse.urlencode({
    "client_id": s["client_id"],
    "client_secret": s["client_secret"],
    "grant_type": "authorization_code",
    "code": "verification-probe",
    "redirect_uri": "http://localhost",
}).encode("utf-8")
req = urllib.request.Request(s["token_uri"], data=data, method="POST")
try:
    with urllib.request.urlopen(req, timeout=15) as resp:
        status, body = resp.status, json.loads(resp.read().decode("utf-8"))
except urllib.error.HTTPError as e:
    status, body = e.code, json.loads(e.read().decode("utf-8"))
err = body.get("error")
ok = (status == 400 and err == "invalid_grant")
print(json.dumps({"client_auth_ok": ok, "http_status": status, "error": err}, indent=2))
if not ok:
    raise SystemExit("ERROR: client credential verification failed")
' "${GOOGLE_OAUTH_CLIENT_SECRETS:-${XDG_CONFIG_HOME:-$HOME/.config}/google-oauth/client_secrets.json}"
```

### 6.3 Live Cloud Console state check

```bash
PROJECT_ID="<PROJECT_ID>"
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 go "https://console.cloud.google.com/auth/audience?project=${PROJECT_ID}"
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 wait "text:Publishing status" --timeout 15000
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 extract text | grep -A3 -E "Publishing status|User type|OAuth user cap" || true

WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 go "https://console.cloud.google.com/apis/dashboard?project=${PROJECT_ID}"
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 wait "text:Enabled APIs" --timeout 15000
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 extract text | grep -iE "gmail|calendar|drive|docs|sheets|slides|forms|tasks|people|youtube" || true
```

### 6.4 Full PKCE round-trip, permanent refresh-token proof, and safe cleanup

Works even when `web3` runs inside rootless Podman with no host loopback listener. After consent, Chromium redirects to `http://127.0.0.1:54321/callback?code=...&state=...` and lands on `chrome-error://chromewebdata/` (`ERR_CONNECTION_REFUSED`). `location.href` loses the URL there, whereas `performance.getEntriesByType("navigation")[0].name` preserves the full callback URL.

1. Generate PKCE state (`0600`) and print the authorization URL:

```bash
python3 -c '
import base64, hashlib, json, os, pathlib, secrets, sys, tempfile, urllib.parse
s = json.loads(pathlib.Path(sys.argv[1]).expanduser().read_text(encoding="utf-8"))["installed"]
state_path = pathlib.Path(sys.argv[2])
verifier = secrets.token_urlsafe(64)
challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode("ascii")).digest()).rstrip(b"=").decode("ascii")
state = secrets.token_urlsafe(24)
redirect_uri = "http://127.0.0.1:54321/callback"
payload = json.dumps({"verifier": verifier, "state": state, "redirect_uri": redirect_uri}).encode("utf-8")
fd, tmp = tempfile.mkstemp(prefix=".tmp-gauth-verify-", dir=str(state_path.parent))
os.fchmod(fd, 0o600)
with os.fdopen(fd, "wb") as fh:
    fh.write(payload)
os.replace(tmp, state_path)
os.chmod(state_path, 0o600)
params = {
    "client_id": s["client_id"],
    "redirect_uri": redirect_uri,
    "response_type": "code",
    "scope": "openid email",
    "access_type": "offline",
    "prompt": "consent",
    "state": state,
    "code_challenge": challenge,
    "code_challenge_method": "S256",
}
print(s["auth_uri"] + "?" + urllib.parse.urlencode(params))
' "${GOOGLE_OAUTH_CLIENT_SECRETS:-${XDG_CONFIG_HOME:-$HOME/.config}/google-oauth/client_secrets.json}" "/tmp/gauth-verify-state.json"
```

2. Open that URL in `web3`, choose the signed-in account, and approve `openid email` (if Google asks for password/2FA/CAPTCHA, run `WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 WEB3_NO_OPEN=1 web3 open novnc` and wait for the user).

3. Wait for the redirect to settle on `ERR_CONNECTION_REFUSED`, then exchange the code, confirm `refresh_token_expires_in` is absent (permanent token), verify `userinfo` and `grant_type=refresh_token`, optionally revoke (only on an unused client), and delete `/tmp/gauth-verify-state.json`:

```bash
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 wait "text:ERR_CONNECTION_REFUSED" --timeout 15000 || true
WEB3_PROFILE=gauth WEB3_SESSION=gauth WEB3_IDLE_TIMEOUT=600 web3 exec '(performance.getEntriesByType("navigation")[0] || {}).name || location.href' \
  | python3 -c '
import json, os, pathlib, sys, urllib.error, urllib.parse, urllib.request
client_path = pathlib.Path(sys.argv[1]).expanduser()
state_path = pathlib.Path(sys.argv[2])
cleanup_state = False
try:
    raw = sys.stdin.read().strip()
    callback_url = json.loads(raw) if raw.startswith("\"") else raw
    parsed = urllib.parse.urlparse(callback_url)
    if parsed.hostname != "127.0.0.1":
        raise SystemExit(f"ERROR: not on loopback callback yet (host={parsed.hostname})")
    cleanup_state = True
    qs = urllib.parse.parse_qs(parsed.query)
    if "error" in qs:
        err_val = qs["error"][0]
        raise SystemExit(f"ERROR: oauth callback returned error={err_val}")
    code = (qs.get("code") or [""])[0]
    got_state = (qs.get("state") or [""])[0]
    st = json.loads(state_path.read_text(encoding="utf-8"))
    assert code, "missing authorization code in callback URL"
    assert got_state == st["state"], "OAuth state mismatch"

    s = json.loads(client_path.read_text(encoding="utf-8"))["installed"]
    def post_form(url, fields):
        data = urllib.parse.urlencode(fields).encode("utf-8")
        req = urllib.request.Request(url, data=data, method="POST")
        try:
            with urllib.request.urlopen(req, timeout=15) as r:
                raw_body = r.read().decode("utf-8")
                return r.status, (json.loads(raw_body) if raw_body.strip() else {})
        except urllib.error.HTTPError as e:
            raw_body = e.read().decode("utf-8")
            try:
                body = json.loads(raw_body) if raw_body.strip() else {}
            except ValueError:
                body = {"raw_status": e.code}
            return e.code, body

    ex_status, tok = post_form(s["token_uri"], {
        "client_id": s["client_id"],
        "client_secret": s["client_secret"],
        "code": code,
        "code_verifier": st["verifier"],
        "grant_type": "authorization_code",
        "redirect_uri": st["redirect_uri"],
    })
    tok_err = tok.get("error")
    assert ex_status == 200 and tok.get("access_token") and tok.get("refresh_token"), f"token exchange failed: status={ex_status} error={tok_err}"
    permanent_rt = "refresh_token_expires_in" not in tok

    access_token = tok["access_token"]
    ureq = urllib.request.Request(
        "https://openidconnect.googleapis.com/v1/userinfo",
        headers={"Authorization": f"Bearer {access_token}"},
    )
    with urllib.request.urlopen(ureq, timeout=15) as r:
        u_status, u_body = r.status, json.loads(r.read().decode("utf-8"))

    rf_status, rf_tok = post_form(s["token_uri"], {
        "client_id": s["client_id"],
        "client_secret": s["client_secret"],
        "refresh_token": tok["refresh_token"],
        "grant_type": "refresh_token",
    })
    skip_revoke = os.environ.get("SKIP_REVOKE") == "1"
    rv_status = None if skip_revoke else post_form("https://oauth2.googleapis.com/revoke", {
        "token": tok["refresh_token"],
    })[0]
    result = {
        "token_exchange_ok": ex_status == 200,
        "permanent_refresh_token": permanent_rt,
        "refresh_token_expires_in": tok.get("refresh_token_expires_in"),
        "userinfo_ok": u_status == 200,
        "userinfo_email": u_body.get("email"),
        "refresh_flow_ok": rf_status == 200 and bool(rf_tok.get("access_token")),
        "revoked_ok": (None if skip_revoke else rv_status == 200),
        "revoke_skipped": skip_revoke,
    }
    print(json.dumps(result, indent=2))
    if not (result["token_exchange_ok"] and result["permanent_refresh_token"] and result["userinfo_ok"] and result["refresh_flow_ok"] and (skip_revoke or result["revoked_ok"])):
        raise SystemExit("ERROR: one or more live OAuth checks failed")
finally:
    if cleanup_state:
        state_path.unlink(missing_ok=True)
' "${GOOGLE_OAUTH_CLIENT_SECRETS:-${XDG_CONFIG_HOME:-$HOME/.config}/google-oauth/client_secrets.json}" "/tmp/gauth-verify-state.json"
```

> **Revoke warning:** Google's `POST https://oauth2.googleapis.com/revoke` revokes **all** tokens for that `(Google account, client_id)` pair across every tool sharing the client. Only revoke on a brand-new unused client; set `SKIP_REVOKE=1` when re-verifying a client already used by live tools.
>
> If `permanent_refresh_token` is `false` (`refresh_token_expires_in` around `604799`), the app is still in `Testing` mode. Return to Step 3.3 and publish to `In production` (or use Path B Personal mode).

## Step 7: Report Concisely

Report without printing raw secrets or tokens:
1. `project_id`, App name (`GAuth`), publishing status (`In production` or `Personal`), and Branding domain (if used)
2. Enabled APIs (11 default or custom list)
3. Saved client JSON path and permissions (`0700` dir, `0600` file)
4. Live verification results from Step 6 (`file_ok`, `client_auth_ok`, `permanent_refresh_token`, `userinfo_ok`, `refresh_flow_ok`, `revoked_ok` / `revoke_skipped`)
5. Reminder to re-authenticate once if upgrading an existing `Testing` project
6. Whether any user action remains (none, or the clickable `novnc` URL if sign-in is still pending)

## Mode Reference

| Mode | Accounts Allowed | Token Lifetime | Unverified Warning | Verification / Audit |
| :--- | :--- | :--- | :--- | :--- |
| **External + In production (unverified)** | Any Google account (up to 100 lifetime users), including Workspace | Permanent (no 7-day expiry) | Once per account (`Advanced -> Go to GAuth (unsafe)`) | None |
| **Personal** (`/auth/overview/personal`) | Single creator account only | Permanent (no 7-day expiry) | None | None |
| **Workspace Internal** | Same Google Workspace org only | Permanent | None | None |
| **External + Testing** *(avoid)* | Manually listed test users only (max 100) | Expires in **7 days** (`invalid_grant`) | Yes | N/A |
