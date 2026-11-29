# discourse-cap-captcha

A [Discourse](https://www.discourse.org) plugin that protects the sign up and
login flows with [Cap](https://trycap.dev), the lightweight open-source
proof-of-work captcha. It works with any self-hosted
[capd](https://github.com/tiagozip/cap) instance and with any Cap standalone
server that exposes `/{siteKey}/siteverify`.

The plugin mirrors the architecture of Discourse's built-in
[`discourse-captcha`](https://github.com/discourse/discourse/tree/main/plugins/discourse-captcha)
plugin, with Cap as the provider.

## How it works

1. The browser loads the Cap `<cap-widget>` web component and it solves the
   proof-of-work challenge automatically in Web Workers. The widget fires a
   `solve` event that carries a single-use token.
2. Every solved token is POSTed to `/cap-captcha/create` and stored in the
   server-side session (15 minute TTL, refreshed on each re-solve). Form
   submissions deposit their token again right before the form's own request.
3. When a gated action runs, the backend consumes the session token and
   verifies it server-side:
   `POST {cap_captcha_server_url}/{site_key}/siteverify` with JSON
   `{"secret": ..., "response": token}`. The secret key is never exposed to
   browsers.

Captcha is enforced on:

- **Account creation** (`UsersController#create`) — the classic signup form and
  the full page sign up.
- **Login code requests** (`SessionController#create_login_code`) — the
  "email me a login code" flow, so bots cannot use it to send mail to arbitrary
  addresses.
- **External/social logins** (`Users::OmniauthCallbacksController#complete`) —
  Google, GitHub, and every other OAuth provider. The widget is rendered next
  to the social login buttons and its token must already be in the session when
  the provider callback arrives. Association requests made by logged-in users
  are never challenged.
- **Password resets** (`SessionController#forgot_password`) — the forgot
  password / reset code email is only sent after verification; resending to the
  same address reuses that solve.

Classic username + password login is deliberately not gated, matching the
built-in `discourse-captcha` plugin.

The widget is rendered:

- next to the social login buttons (`after-login-buttons` outlet),
- after the user fields on the create account form
  (`create-account-after-user-fields` outlet),
- in the email step of the code login form, which also serves the password
  reset flow (`code-login-email-step-fields` outlet).

## Requirements

- A Cap server (capd v4+) reachable from your Discourse server **and** your
  visitors' browsers.
- A recent Discourse (2025+) — the plugin uses the `registerBehaviorTransformer`
  plugin API and the `create-account-after-user-fields` /
  `code-login-email-step-fields` plugin outlets, matching current `main`.

## Setup

### 1. Create a site key in the Cap dashboard

In your capd dashboard:

1. **Keys → Create key** and note the **site key** and **secret key** (the
   secret is shown only once).
2. Make sure your Discourse origin is allowed to call the challenge endpoints:
   **Instance settings → CORS** should either allow any origin (default) or
   include your Discourse URL. The same setting is also available per key as
   `corsOrigins`.
3. Recommended key settings for a Discourse signup form:
   - **Serve widget files from this server** on (Instance settings → Widget
     files). The plugin then loads the widget and its WASM solver from your own
     server and no third-party CDN is contacted.
   - Keep **block non-browser user agents** off, or the widget's fetches can be
     blocked depending on browser and extensions.

### 2. Install the plugin

Standard Discourse plugin install (Docker/launcher):

```sh
cd /var/discourse
./launcher edit app   # or edit containers/app.yml directly
# add the plugin repo to the hooks:
#   after_code:
#     - exec:
#         cd: $home/plugins
#         cmd:
#           - git clone https://github.com/parchlinux/discourse-cap-captcha.git
./launcher rebuild app
```

For development installs, clone it into `plugins/`:

```sh
cd discourse/plugins
git clone https://github.com/parchlinux/discourse-cap-captcha.git
```

### 3. Configure site settings

Admin → Settings → **Cap Captcha**:

| Setting | Description |
| --- | --- |
| `cap_captcha_enabled` | Enable the captcha |
| `cap_captcha_site_key` | Site key from the Cap dashboard |
| `cap_captcha_secret_key` | Secret key from the Cap dashboard (server-side only) |
| `cap_captcha_server_url` | Base URL of your Cap server, no trailing slash (default `https://cap.parchlinux.com`) |
| `cap_captcha_widget_url` | Optional. Full URL of the widget script; leave empty to load it from your Cap server (`/assets/widget.js`) |

If the plugin is enabled but keys are missing, a problem appears on the admin
dashboard, and signups fail closed with "captcha not configured" until keys are
set.

## Notes and troubleshooting

- **Do not run this alongside `discourse-captcha`.** Both register the same
  `create-account` / `request-login-code` behavior transformers and both would
  inject a captcha into the same forms. Disable one of them.
- **Tokens are single-use.** Cap deletes a token when it is verified, so the
  widget resets and re-solves after every submission (matching the built-in
  captcha plugin's behavior). If verification fails because the token expired
  (solved more than ~2 hours before submitting), the widget shows an error and
  the visitor can retry.
- **Content Security Policy.** Discourse's default CSP
  (`script-src 'strict-dynamic' 'wasm-unsafe-eval'`, `worker-src blob:`) is
  compatible with the Cap widget out of the box; the plugin passes the page's
  CSP nonce to the widget for its instrumentation frame. If you use a custom
  strict CSP, keep `'strict-dynamic'` or add your Cap server and
  `cdn.jsdelivr.net` to `script-src`/`connect-src`.
- **Widget script fallback.** The plugin first tries
  `{cap_captcha_server_url}/assets/widget.js` (self-hosted, recommended). If
  the Cap server's asset server is disabled or unreachable it falls back to the
  pinned jsDelivr build. Set `cap_captcha_widget_url` to force a specific URL.
- **Errors from the widget** are logged to the browser console as
  `Cap widget error: <code> <message>`. Common codes are listed in Cap's
  [troubleshooting docs](https://trycap.dev/docs).
- **Verification failures** are logged server-side as
  `Cap captcha verification error: ...` /
  `Cap siteverify rejected the token ...` with the Cap error code (e.g.
  `Token expired`, `Invalid site key or secret`).

## Development

Run the plugin's specs from a Discourse checkout:

```sh
rspec plugins/discourse-cap-captcha/spec
```

## License

MIT
