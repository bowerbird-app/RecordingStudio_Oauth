# Dummy app

This Rails host proves `recording_studio_oauth` as an authorization server.

## What it covers

- Devise sign-in (`admin@admin.com` / `Password`)
- Accessible grants on Workspace, Folder, and AdminRoot
- Named APIs `public` and `operations` (`api_key` is that label, not a secret)
- Seed Demo App plus a public WordPress app whose redirect is the host relay
- Studio Workspace, Docs Workspace, and Product Docs (folder under Studio, not a Connect row)
- Site Settings name `Studio` on both workspace roots
- Outbound dummy providers `:fake_drive` (`kind: :root`) and `:fake_drive_user` (`kind: :user`) share the local `/fake_oauth/*` adapter
- Mounted OAuth, API, Admin, Accessible, Site Settings, and Attachable engines
- Staff Admin Registered apps can add an app (New app, not primary), pick Public or Operations, show credentials once, and revoke. Secret is a Public or Has a secret badge with a short tooltip. Status is an Active or Revoked badge. Revoked is danger. Operations apps can Connect on Admin. Public apps cannot. The Registered apps dashboard puts Registered apps and Active connections on the first row. Self-registered apps, connections granted, and connections revoked sit on the row below, chart the last 30 days without x-axis labels, and show current list-row counts on the headline. Self-registered opens the apps list at Source self-registered. Granted and revoked open the Connections list at Active or Revoked. Old `connections=granted` and `connections=revoked` links still filter Registered apps to that window. Registered apps filters Source, Status (active by default), and API inline from the dummy's Public and Operations APIs.
- RFC 8414 on the host `/.well-known` paths, including `/.well-known/oauth-authorization-server/recording_studio_oauth`
- RFC 7591 self-registered apps at `POST /recording_studio_oauth/register` (dummy turns this on)
- RFC 9728 path-inserted protected-resource metadata at `/.well-known/oauth-protected-resource/recording_studio_mcp`
- Rounded Flatpack theme. Connect uses a centered login-style frame. The access list has no back control and sits in a Card with default padding. A person with one eligible workspace skips that list and lands on permissions. The permissions screen starts at View unless the host sets `config.default_consent_role`. Reconnect shows a Flatpack tooltip. Permission and error keep PageNav. Connected apps and staff admin stay on Recording Studio default layout.
- Turbo plus Admin screen controllers, so staff registered-apps table rows load

API is mounted so the dummy looks like a real host. Token URL stays on the API engine. Machine keys stay there. Boot registers `authorization_code` and `refresh_token` on that same URL, and `rsoauth_at_` bearer tokens authenticate through `TokenAuthenticator`. Dummy `access_actor_types` include `RecordingStudioApi::ApiClient` so `client_credentials` still works.

## Quick start

Dummy credentials (`config/credentials.yml.enc`) use the shared RecordingStudio_* development master key. Set `RAILS_MASTER_KEY` or write that key to `config/master.key` (gitignored). Do not generate a per-repo dummy key.

```bash
cd test/dummy
bundle install
bin/rails db:setup
bin/dev
```

Open port 3000. Sign in with `admin@admin.com` / `Password`. Switch to the Admin root before opening staff admin.

Dummy writes resolved engine paths to `app/assets/tailwind/gem_sources.css` before each `tailwindcss:build` or `tailwindcss:watch`. Import that file from `application.css`. Hardcoded `@source` globs miss gems installed under `/usr/local/lib/ruby/gems`, and without those classes PageNav back collapses. The generated file is gitignored.

Page-only review shots live in `doc/review/`.

## Routes

- `/` dummy home
- `/recording_studio_oauth/oauth/authorize` Connect (public apps)
- `/recording_studio_oauth/apis/operations/oauth/authorize` Connect (operations apps). Ops MCP `resource` is `/recording_studio_mcp/apis/operations`.
- `/recording_studio_oauth/connect` central Connect relay start
- `/recording_studio_oauth/callback` central Connect relay callback
- `/recording_studio_oauth/connected_apps` connected apps
- `/admin` staff admin (switch the dummy to the Admin root first)
- `/recording_studio_api/oauth/token` API token URL
- `/.well-known/oauth-authorization-server/recording_studio_oauth` authorization-server metadata
- `/recording_studio_oauth/register` Dynamic Client Registration
- `/.well-known/oauth-protected-resource/recording_studio_mcp` MCP protected-resource metadata
- `/.well-known/oauth-protected-resource/recording_studio_mcp/apis/operations` operations MCP protected-resource metadata
- `/users/sign_in` Devise
