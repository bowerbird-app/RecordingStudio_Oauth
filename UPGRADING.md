# Upgrading

## 0.30.0

No Oauth migration. Install Oauth `0.30.0`. Issued tokens, grants, and
scopes stay the same.

Staff-registered apps may save extra callback schemes only when the host
sets `config.allowed_custom_redirect_schemes`. Example:

```ruby
config.allowed_custom_redirect_schemes = %w[grokbot cursor]
```

The default is no extra schemes. Self-registered (DCR) apps still require
https or loopback http. Invalid or reserved scheme names raise
`ArgumentError` at boot. Connect redirects 302 to the registered URI.

## 0.29.0

No Oauth migration. Install Oauth `0.29.0`. Issued tokens, grants, and
scopes stay the same.

Connect still defaults the permissions screen to View. Hosts that want a
higher starting role can set `config.default_consent_role` to a role name
or `"highest"`. The chosen role never goes above the signed-in person's
Accessible grant. A `role` query value that is not eligible falls back to
that default on GET. POST still rejects a role the person cannot grant.
Invalid `default_consent_role` values raise `ArgumentError`.

Dummy and development lockfiles pick up `action_text-trix` `2.1.21`,
`crass` `1.0.10`, `rack` `3.2.9`, and `websocket-driver` `0.9.2`. Dummy
`image_processing` is `2.3.1`. Gemspec floors are unchanged.

## 0.28.0

No Oauth migration. Install Oauth `0.28.0`. Issued tokens, grants, and
scopes stay the same.

When a signed-in person opens Connect authorize without
`access_recording_id` and has exactly one eligible workspace, Connect
selects that workspace and opens the permissions screen. Two or more
workspaces still show the list. Zero workspaces still show the empty
state. A present `access_recording_id` that is unknown or not eligible
is still rejected and does not fall back to the only workspace.

## 0.27.2

No Oauth migration. Install Oauth `0.27.2`. Issued tokens, grants, and scopes stay the same.

Hosts that copied `config/locales/en.yml` should add the new `recording_studio.oauth` keys: `errors.pkce_s256_required`, `errors.pkce_method_s256`, `errors.invalid_return`, `errors.connect_did_not_finish`, `clients.self_registered_app`, and `clients.connected_app`.

HTML error pages read a `copy` code on the error. They no longer match the English sentence. Connect and Connected apps translate a blank app name and the stored default `Self-registered app` when they show it. The registration response still returns that stored English name. The authorize redirect's PKCE `error_description` follows the locale. In English it is the same sentence. Token and registration JSON `error_description` stay English.

Dummy and development lockfiles pick up `websocket-driver` `0.9.1` and `websocket-extensions` `0.3.0` (GHSA-pf93-24xc-xgxc). Gemspec floors are unchanged.

## 0.27.0

Install Oauth `0.27.0` and Accessible `>= 0.61.1`, `< 2.0`. Connect uses
`grant_self_delegated_access` so a view or edit member can connect an app
to their own account at or below their role. A different-role reconnect
updates the grant in place. Oauth does not revoke or void it. No Oauth
migration. Issued tokens, grants, and scopes stay the same.

Hosts that copy Accessible locale files should add
`errors.self_delegated_not_a_member`, `errors.self_delegated_existing_grant`,
and `errors.self_delegated_depends_on_invalid`. A missing `depends_on` uses
`errors.dependent_missing_manager`. A role above the member's own uses
`errors.role_exceeds_manager`. Oauth still ships English only.

Dummy and development pins: Accessible `~> 0.61` (`v0.61.1`).

## 0.26.1

Install Oauth `0.26.1`. Pick one migration route. Either let the engine
append its migrations path, or copy them with
`recording_studio_oauth:migrations` (or `install:migrations`). Do not do
both: that loads two `AddPluginKeyToRecordingStudioOauthClients` classes
and raises `DuplicateMigrationNameError`.
`20261119120001_add_plugin_key_to_recording_studio_oauth_clients` replaces
`20261027000001` of the same class so it no longer collides with
Downloadable's `20261027000001`. The new file no-ops when `plugin_key`
already exists. If you copied migrations, delete the old copied
`20261027000001` file from `db/migrate`. Issued tokens, grants, and
scopes stay the same.

## 0.26.0

No Oauth migration. Install Oauth `0.26.0`. Issued tokens, grants, and
scopes stay the same. Gemspec floors are unchanged.

Hosts MUST run the Recording Studio 7.4, 7.5 and 7.7 migrations if they have not.

flat_pack 0.2.0 is supported; hosts moving to 0.2 must remove the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration.

Development and dummy pins: Recording Studio `~> 7.8` (`v7.8.0`), Flatpack
`~> 0.2` (`v0.2.0`), Accessible `~> 0.58` (`v0.58.0`), Admin `~> 2.20`
(`v2.20.0`), API `~> 1.21` (`v1.21.2`), Attachable `~> 0.34` (`v0.34.0`),
Cache `~> 0.8` (`v0.8.0`), Icons `~> 0.5` (`v0.5.0`), Logs `~> 0.9`
(`v0.9.0`), Metrics `~> 0.10` (`v0.10.0`), Moveable `~> 6.1` (`v6.1.0`),
Site Settings `~> 0.7` (`v0.7.0`), Trashable `~> 1.3` (`v1.3.0`), and dummy
Root Switchable `~> 0.17` (`v0.17.0`). Internationalization stays `v0.3.0`.

## 0.25.0

No Oauth migration. Install Oauth `0.25.0`. Issued tokens, grants, and
scopes stay the same.

0.x ecosystem runtime caps are `< 2.0`. Floors stay at the last tested
release: Accessible `>= 0.44.0`, Cache `>= 0.6.0`, Metrics `>= 0.9.0`,
Site Settings `>= 0.6.0`, Trashable `>= 0.17.0`, and Flatpack
`>= 0.1.376`. API stays `>= 1.0.0, < 2.0`. Recording Studio stays
`>= 7.1.0, < 8.0`. Admin stays `>= 2.16.0, < 3.0`. Rails and
`view_component` are unchanged. Development and dummy pins stay on the
same tags.

## 0.24.0

No Oauth migration. Install Oauth `0.24.0`, Recording Studio `>= 7.1.0, < 8.0`,
and Recording Studio API `>= 1.0.0, < 2.0`. Issued tokens, grants, and scopes
stay the same.

Core `after_service` and `around_service` hooks see secrets hidden for these
services. `call` still returns the real result. The `around_service` argument
is a copy, and that copy is the same class. Secret readers and secret
instance variables are absent on the copy. A hook that called one of those
readers now raises `NameError`. Nested hashes, arrays, and records are
covered. Ids, `client_id`, scopes, expiry, and success or failure stay.

- `AuthenticateOauthClient`
- `CreateOauthAuthorization`
- `CreateOauthClient`
- `DisconnectOutboundConnection`
- `FinishCentralRelay`
- `FinishOutboundConnect`
- `IssueDelegatedAccessToken`
- `LookupOutboundConnection`
- `PrepareOauthAuthorize`
- `RecordExternalInstall`
- `RefreshOutboundConnection`
- `RegisterOauthClient`
- `ResolveOauthClient`
- `StartCentralRelay`
- `StartOutboundConnect`
- `UpdateOauthClient`
- `VerifySessionToken`
- `LookupInboundConnection`
- `VoidOauthAuthorization`

`VoidOauthAuthorization` gives the hook a copy of the authorization. That
copy's client is a separate record with the session secret hidden. Its
access tokens, refresh tokens, and authorization codes are empty. The
caller's authorization still has those records. A client copy does not
load its authorizations or external installs. `LookupInboundConnection`
gives the hook a copy of the service taken before the lookup runs. The
result is ids, names, and times. The authorization list is not on that
copy.

`PrepareOauthAuthorize` keeps `grant_type`, `client_id`, `redirect_uri`,
`scope`, `resource`, `token_type_hint`, `response_type`, `code_challenge`,
and `code_challenge_method` on the copy. Other request params are dropped.

API 1.0 counts rejected bearer tokens on `api_failed_auth` (20 per minute
by default). The dummy turns that limiter off with the other test limiters.
A host test suite that already turns the other limiters off should turn
this one off too, or a burst of rejected tokens returns 429.

Attachable main still pins API `< 1.0`. Published Attachable through
`0.30.0` does too. Site Settings `0.6.0` needs Attachable. Oauth `0.24.0`
cannot be released until Attachable ships a release that allows API 1.
This repo checks out Attachable `v0.28.0` and opens that one requirement
so the suite can boot. Hosts cannot use that checkout.

## 0.23.0

No Oauth migration. Install Oauth `0.23.0`. Issued tokens and grants stay
valid.

Return patterns match a parsed URL. A star is the whole host, or the first
label of a host with at least two more labels (`*.example.com`). Scheme,
port, path, and query have to match. `https://*/...` still matches any
ordinary host, and the admin form warns. Patterns that no longer match fail
until staff save a new pattern. A connect already in progress can fail. The
signed return lasts 10 minutes.

Staff redirect URLs follow the https-or-loopback rule when that list
changes. Plain http on a public host is rejected. A username in the URL is
rejected. Leave the list unchanged to revoke or edit the rest of a legacy
app. Return-pattern checks use that same change-only rule.

## 0.22.0

No Oauth migration. Install Oauth `0.22.0` and Recording Studio `>= 7.0, < 8.0`.

`RecordingStudio.root_recording_for` only finds a root. Create one with
`RecordingStudio.create_root_recording!(recordable, actor:)`. The dummy
`authorize_write` callback still allows a write when an actor is present.
Pass that actor. Do not set `allow_unauthorized_writes`.

Copy Recording Studio migration
`20261114090000_add_root_recording_id_to_recording_studio_events` into the
host before writing events. `recording_studio_events.root_recording_id` is
required.

Trashable `0.17.0` removed `recording_studio_trashable_kept_sql`. Kept
lookups use `Recording.kept`. Admin `2.15.0` removed
`site_admin_recording_resolver`. Staff admin uses
`access_recording_resolver`. Site screens also need Accessible
`admin_root_resolver` to return that same kept admin root. The dummy
sets both.

Runtime ranges are Recording Studio `>= 7.0, < 8.0`, Accessible
`>= 0.44.0, < 1.0`, Admin `>= 2.16.0, < 3.0`, API `>= 0.24.0, < 1.0`,
Cache `>= 0.6.0, < 1.0`, Metrics `>= 0.9.0, < 1.0`, Site Settings
`>= 0.6.0, < 1.0`, Trashable `>= 0.17.0, < 1.0`, and Flatpack
`>= 0.1.376, < 1.0`. Dummy and development pin those release tags, plus
Attachable `v0.28.0`, Moveable `v5.0.0`, Logs `v0.8.0`, Root Switchable
`v0.16.0`, Internationalization `v0.3.0`, Cache `v0.6.3`, and Icons
`v0.2.1`. Logs, Root Switchable, and Internationalization moved because
their previous tags do not allow Recording Studio 7. They are not new
Oauth gemspec dependencies.

OAuth authorize, token, scope, PKCE, and redirect behavior is unchanged.

## 0.21.9

No Oauth migration. Install Oauth `0.21.9` to allow Recording Studio
`>= 6.0, < 8.0`. The lower bound is unchanged. This release does not require
core 7. Dummy and development stay on tag `v6.7.0`.

## 0.21.8

No Oauth migration. Install Oauth `0.21.8`. Dependency ranges are unchanged.
Development and dummy pins are the current release tags (Recording Studio
`v6.7.0`, Accessible `v0.32.0`, API `v0.23.1`, Flatpack `v0.1.357`, Trashable
`v0.14.0`).

Oauth removes Accessible's partial `:code` log filter and keeps `/\Acode\z/`.
`code_challenge` and `country_code` stay in the logs. The authorization `code`
parameter stays filtered.

The mounted root switch page requires an Accessible `:view` grant on the
current root. Trashable `0.14.0` adds nullable `purge_at` on recordings.
Install that gem's migration in the host.

## 0.21.7

No Oauth migration. Install Oauth `0.21.7`. Runtime ranges are Recording Studio
`~> 6.0`, Admin `>= 2.0, < 3.0`, and `< 1.0` on the 0.x ecosystem gems (API
`>= 0.5.2`, Accessible `>= 0.18`, Cache `>= 0.5`, Metrics `>= 0.3`, Site
Settings `>= 0.2`, Trashable `>= 0.10`). Dummy and development pins stay on
the current tags, including API `v0.22.1` and Recording Studio `v6.1.0`.

## 0.21.6

No Oauth migration. Install Oauth `0.21.6` to allow Recording Studio API
`>= 0.5.2, < 0.23`. Dummy and development pin API tag `v0.22.1`. RS_API
0.22.1 adds `RecordingStudioApi::RateLimit`. Oauth needs no code change.

## 0.21.5

No Oauth migration. Install Oauth `0.21.5` to allow Recording Studio API
`>= 0.5.2, < 0.22`. Dummy and development pin API tag `v0.21.0`. RS_API
0.21.0 only adds public helpers (`RequestPayload`, `InvalidParentInput`).
Oauth needs no code change.

## 0.21.4

No Oauth migration. Install Oauth `0.21.4` to allow Recording Studio API
`>= 0.5.2, < 0.21`. Dummy and development pin API tag `v0.19.0`, Moveable
tag `v4.1.1`, and Icons tag `v0.1.3`. Do not add Moveable or Icons to this
gemspec. Hosts that lock API 0.19+ pin those gems themselves. Latest Icons
`v0.2.1` needs Recording Studio `>= 6.3.0`; this dummy stays on `v6.1.0`.
OAuth user writes on RS_API 0.20.0 record the signed-in user
(`access_grant.actor`) as the event actor and the OAuth app as the
impersonator; that change comes from RS_API 0.20, not from Oauth, and
Oauth needs no code change.

## 0.21.3

No Oauth migration. Install Oauth `0.21.3`. Pin Flatpack `>= 0.1.341` at tag
`v0.1.341`. Keep `view_component` `>= 4.14, < 5`.

Connect and staff Registered-app screens use the Flatpack 0.1.341 PageNav
block API. Do not copy those views into the host, and do not pass removed
kwargs to `FlatPack::PageNav::Component`.

```erb
<% flat_pack_page_nav(round: true, style: :default) do |nav| %>
  <% nav.with_back(tooltip: "Go back") %>
  <% nav.with_close(href: root_path, tooltip: "Close") %>
<% end %>
```

History back is used when `with_back` has no `href`. The connect layout
renders `flat_pack_page_nav_tag`. Consent and error set `with_back`. The
Connect list has no PageNav. `FlatPack::Card::Component` still does not
take `style:`; use `background:`, `border:`, `hover:`, and `shadow:`.

## 0.21.2

No Oauth migration. Install Oauth `0.21.2`. The gem still does not write
through core. Dummy `authorize_write` and test/seed actors are only for
the dummy app against Recording Studio 6.5.0 fail-closed writes. Hosts
set their own authorizer and actor.

## 0.21.1

No Oauth migration. Install Oauth `0.21.1`. Host lockfiles should pick up
Rails 8.1.4.1 plus rack 3.2.8, nokogiri 1.19.7, loofah 2.25.3, and
rails-html-sanitizer 1.7.2. The `recording_studio_api` cap stays
`>= 0.5.2, < 0.18`.

## 0.21.0

No Oauth migration. Install Oauth `0.21.0`. Host auth config keys are
unchanged. Connect uses Accessible `ControllerAuth` and Accessible
recording lookups. Staff Oauth admin uses Admin
`access_recording_resolver` for the Admin root. Role ranks follow
`RecordingStudio::Access.roles`.

## 0.20.0

No Oauth migration. Install Oauth `0.20.0`. A missing
`config/recording_studio_oauth.yml` still leaves gem defaults. A file that
exists but will not parse fails boot instead of being ignored.

## 0.19.1

No Oauth migration. Install Oauth `0.19.1` to allow Recording Studio API
`>= 0.5.2, < 0.18`. Dummy and development pin API tag `v0.17.1` and keep
Logs tag `v0.4.1`. No code change. Do not add Logs to this gem.

## 0.19.0

Install Oauth `0.19.0`. Run `rails recording_studio_oauth:install:migrations`
and `db:migrate`. `plugin_key` on registered apps is nullable. Existing rows
stay `NULL`. No backfill.

Staff can set `plugin_key` on a registered app. Self-registered apps cannot.
One key may be on several apps.

Ask whether the current person is connected through that key, and how many
people are, with:

```ruby
RecordingStudioOauth.inbound_connection_status(
  plugin_key: :inbound_demo,
  root: workspace_root_recording,
  actor: current_user
)
# { connected: true/false, connected_count: Integer or nil }
```

`connected` is only for that actor. `connected_count` is returned only to a
root admin. List the people (no names, emails, or tokens) with
`RecordingStudioOauth.inbound_connections(...)`. Non-admins get `[]`.
`connected_count` matches that list's size.

## 0.18.0

No Oauth migration. Install Oauth `0.18.0`.

Pin Recording Studio `>= 6.1.0` at tag `v6.1.0`. Pin Flatpack `>= 0.1.315` at
git ref `1fcbafe94f8eb118f0a22182f63f5110fcc97a56` (version `0.1.319`). Keep
`view_component` at `>= 4.14, < 5`.

`config.layout_name` is gone. Set `config.layout` instead:

```ruby
RecordingStudioOauth.configure do |config|
  config.layout = nil
  # config.layout = "admin"
  # config.layout = false
  # config.layout = ->(controller:) { "application" if controller.devise_controller? }
end
```

`nil` uses `recording_studio/default_layout`. `false` renders no layout. A
string is a layout name. A callable must take `controller:` as a keyword and
return a string, `nil`, or `false`. Anything else raises `ArgumentError`.

On the host `ApplicationController`:

```ruby
recording_studio_layout { RecordingStudioOauth.configuration.layout }
```

Do not include `RecordingStudio::UsesDefaultLayout`. Do not call
`layout "recording_studio/default_layout"`.
`bundle exec rake recording_studio:check_layouts` fails when a controller
hard-codes that layout.

The default layout renders one `FlatPack::PageTitle` from `content_for :title`
and `content_for :subtitle`. Remove the page's own `PageTitle` for that
heading so the page has one `<h1>`.

Back and close:

```erb
<% flat_pack_page_nav(
  round: true,
  style: :default,
  back_href: apps_path,
  back_tooltip: "Apps",
  anchor_href: root_path,
  anchor_tooltip: "Close"
) %>
```

Right-side actions:

```erb
<% register_page_nav "Save", app_path, role: :primary %>
```

`recording_studio_page_nav` is gone. `FlatPack::PageNav::Component` no longer
takes `back_href:` or `anchor_href:`. `FlatPack::Card::Component` no longer
takes `style:`. Use `background:`, `border:`, and `shadow:`.

In a layout you still render yourself, link `flat_pack/variables`,
`flat_pack/application`, and `flat_pack/rich_text` before `tailwind`.

Sibling gems pinned below Recording Studio 6 still declare `recording_studio`
`< 5` on those tags. Require `test/support/widen_recording_studio_requirement`
from the Gemfile so `bundle install` can resolve `6.1.0`, and from
`config/boot.rb` before `Bundler.setup`.

Admin `v2.2.0` still calls `recording_studio_page_nav`. Dummy pins Admin
`v2.7.0`, which uses `config.layout` instead of `config.engine_layout`.
Root Switchable `v0.8.0` still passes `anchor_label:` to PageNav. Dummy
overrides that one page at
`test/dummy/app/views/recording_studio_root_switchable/root_switches/show.html.erb`.
The dropdown stays on `v0.8.0` because `v0.10.0` calls `button_attributes`,
which Flatpack `0.1.319` does not define.

## 0.17.0

No Oauth migration. Install Oauth `0.17.0`.

Every `register_outbound_provider` call must pass `kind: :root` or `kind: :user`.
Missing or unknown kinds raise. Workspace Connect (`owner=root`) only works for
`:root` providers. Personal Connect (`owner=user`) only works for `:user`
providers. Omitting `owner` still defaults the same way: workspace when
`root_recording_id` is present, personal when it is not. That default is not
changed to match the provider kind.

List registered providers with `RecordingStudioOauth.outbound_providers`. Each
entry has `key`, `kind`, and the other registration fields that are safe to
read. It never includes `client_secret`, tokens, or the HTTP adapter. Display
name, description, and icon are not part of Oauth.

Read both connection slots with
`RecordingStudioOauth.combined_connection_status(provider:, root:, actor:)`.
That returns `{ workspace:, personal: }` as `:missing`, `:active`, or
`:needs_reconnect`, using the same view-access gate as lookup. It does not
merge the slots. `connection_for`, `connection_status`, and
`connected_user_count` keep the same signatures.

Dummy now registers `:fake_drive` (`kind: :root`) and `:fake_drive_user`
(`kind: :user`) against the same fake HTTP adapter.

## 0.16.0

Install Oauth `0.16.0`. Run `bin/rails generate recording_studio_oauth:migrations`
and `bin/rails db:migrate`.

Personal outbound connections now store the workspace chosen at Connect.
Lookup only returns a personal row when its root matches the root you pass.
The same person can connect the same provider to two workspaces. Shared roots
stay rejected.

Hosts that posted `owner=user` without a root must pass the current workspace
`root_recording_id`. Explicit `owner=user` with `root_recording_id` still
creates a personal row on that root. Omitting `owner` while sending
`root_recording_id` still starts a workspace Connect.

Count people with a working personal connection on a workspace:

```ruby
RecordingStudioOauth.connected_user_count(provider: :google_drive, root: workspace_root)
```

That count is `active` personal rows only. It excludes `needs_reconnect`
(including leftover null-root rows), revoked rows, workspace-owned rows, and
other workspaces. It does not take an actor and does not read tokens.

Active personal rows that have no `root_recording_id` become `needs_reconnect`.
They stay in the table. Lookup does not return them for any workspace. They
are not counted.

Personal lookup requires view access on the stored root. Losing view access
returns `nil` without deleting or revoking the row. Restoring view access
makes the same row usable again.

`connection_for`, `connection_status`, and `connection_id_for` still take
`provider:`, `root:`, and `actor:`.

## 0.15.1

No Oauth migration. Install Oauth `0.15.1` to allow Recording Studio API
`>= 0.5.2, < 0.17`. Dummy and development still pin API tag `v0.14.0`. No code change.

## 0.15.0

No Oauth migration. Install Oauth `0.15.0`.

Ask connect vs reconnect without touching tokens:

```ruby
RecordingStudioOauth.connection_status(provider:, root:, actor:)
# :missing, :active, or :needs_reconnect

RecordingStudioOauth.connection_id_for(provider:, root:, actor:)
# id for DELETE /outbound/connections/:id, or nil
```

Those helpers use the same ownership and access rules as
`connection_for`. They never refresh. `connection_for` is unchanged.

## 0.14.1

No Oauth migration. Install Oauth `0.14.1` to allow Recording Studio Metrics
`>= 0.3, < 1.0`. Dummy and development pin Metrics tag `v0.5.0`. No code change.

## 0.14.0

Install Oauth `0.14.0`. Run `bin/rails generate recording_studio_oauth:migrations`
and `bin/rails db:migrate`. That adds `recording_studio_oauth_outbound_connections`
and `recording_studio_oauth_outbound_handshakes`, plus a foreign key from
handshake `root_recording_id` to recordings (`on_delete: :cascade`).

Configure Active Record encryption if the host does not already. This gem encrypts
outbound access tokens, refresh tokens, and handshake verifiers with `encrypts`.

Start Connect with `POST /outbound/:provider/connect`. GET is rejected.
Disconnect stays `DELETE /outbound/connections/:id`.

Inbound OAuth behavior, routes, and tables are unchanged.

Register an outbound provider in an initializer:

```ruby
RecordingStudioOauth.register_outbound_provider(
  key: :google_drive,
  authorize_url: "https://accounts.google.com/o/oauth2/v2/auth",
  token_url: "https://oauth2.googleapis.com/token",
  scopes: ["https://www.googleapis.com/auth/drive.readonly"],
  pkce: true,
  refresh: true,
  revoke_url: "https://oauth2.googleapis.com/revoke"
)
```

Put `client_id` and `client_secret` in
`credentials.recording_studio_oauth.outbound.google_drive`, or pass them as
registration arguments.

Look up a usable token with
`RecordingStudioOauth.connection_for(provider:, root:, actor:)`.
That returns the actor's own user-level connection when it exists, otherwise the
root-level connection if the actor has at least view access. It refreshes an
expired token. It returns `nil` when there is no usable connection.

Root admins create and disconnect a root-level connection. Anyone with view
access may use it. A user-level connection is only for that person. Roots with
`shared: true` cannot own a root-level connection.

The callback consumes the handshake row before it calls the provider token
endpoint. A failed exchange does not un-consume that row.

Refresh locks the connection row before it writes. If another process revoked
the row, changed status, or rotated the refresh token during the provider call,
this attempt writes nothing.

Logs filter the `code` query param as an exact key (`/\Acode\z/`). They do not
filter `code_challenge` or `country_code`.

Delete expired or consumed handshake rows with
`bin/rails recording_studio_oauth:cleanup_outbound_handshakes` or
`RecordingStudioOauth::OutboundHandshake.cleanup_stale`.

## 0.13.2

No Oauth migration. Install Oauth `0.13.2`. Registered-apps charts
(Self-registered apps, Connections granted, Connections revoked) show the last
30 days and hide x-axis labels. Card numbers still count current list rows.
Section actions stay secondary. Metrics timeseries APIs are unchanged.

## 0.13.1

No Oauth migration. Install Oauth `0.13.1` to allow Recording Studio API
`>= 0.5.2, < 0.15` (API 0.14.0). Dummy and development pin API tag `v0.14.0`
and Logs tag `v0.4.1`. API 0.14.0 needs Logs `~> 0.4.1`.

## 0.13.0

No Oauth migration. Install Oauth `0.13.0`. Registered apps `New app` is
secondary. List filters sit inline. Self-registered, granted, and revoked keep
their last-12-months area charts. Card numbers count the same current rows as
their lists. Granted and revoked open the Connections list
(`oauth_connections`) at Active or Revoked. Self-registered opens Registered
apps with Source self-registered. `connections=granted` and
`connections=revoked` still filter Registered apps. Metrics timeseries APIs and
the `recording_studio_metrics` `>= 0.3, < 0.6` range are unchanged.

## 0.12.7

No Oauth migration. Install Oauth `0.12.7` to allow Recording Studio Metrics
`>= 0.3, < 0.6` (Metrics 0.5.0). Dummy and development pin Metrics tag `v0.5.0`
and API tag `v0.13.1`. Registered-apps charts pass `{ x:, y: }` points from
`chart_series` through unchanged.

## 0.12.6

No Oauth migration. Install Oauth `0.12.6` to allow Recording Studio API
`>= 0.5.2, < 0.14` (API 0.13.0). Dummy and development pin API tag `v0.13.0` and Logs tag `v0.4.1`.

## 0.12.5

No Oauth migration. Install Oauth `0.12.5`. Staff Admin Registered apps shows
three charts (self-registered apps, connections granted, connections revoked).
They read the existing OAuth metrics and open the Registered apps list. Count
cards are compact on the first row. Charts sit on the row below and cover the
last 12 months. Granted and revoked charts open the list filtered to apps with
a grant or revoke in that window. The list filters Source, Status (active by
default), and API from `RecordingStudioApi.configuration.api_names`. Add the
same widget keys on a host dashboard section if you want them there too. Mark
compact on the two count widgets so they stay on the first row.

## 0.12.4

No Oauth migration. Install Oauth `0.12.4`. Connect public rows use
`config.connectable_root_recordable_type_names` (default `["Workspace"]`).
A parentless MessageGroup is not a Connect row. Nested grants stay hidden.
AdminRoot is still operations-only via `admin_root_recordable_type_names`.
If your Connect roots are not named `Workspace`, set the allowlist to those
type names.

## 0.12.3

No Oauth migration. Install Oauth `0.12.3`. Connect lists grants whose parent
is a top-level root. Nested grants (folder, support ticket message group) no
longer appear. Grant on the workspace, or on AdminRoot for operations apps,
if the person should Connect there. Existing authorizations stay as they are.

## 0.12.2

No Oauth migration. Install Oauth `0.12.2` to allow Recording Studio API
`>= 0.5.2, < 0.12` (API 0.11.0). Dummy still pins API tag `v0.10.0` until
0.11.0 is released.

## 0.11.0

No Oauth migration. Install Oauth `0.11.0` and move `recording_studio_metrics`
to `~> 0.3` (tag `v0.3.1`). The new `oauth_clients.self_registered_over_time`
metric registers automatically with the other OAuth metrics.

## 0.10.2

No Oauth migration or host code change. Install Oauth `0.10.2` to get the
named-API `POST /apis/:api_key/register` route that the metadata already
advertises.

## 0.10.1

No Oauth migration or host code change. Install Oauth `0.10.1`. Widen Recording
Studio API to `>= 0.5.2, < 0.8` (dummy tag `v0.7.0`). Metrics must be
`~> 0.2, >= 0.2.2` (dummy tag `v0.2.2`) so API `0.7` can resolve.

## 0.10.0

No Oauth migration. Install Oauth `0.10.0` and add `recording_studio_trashable`
at tag `v0.10.0` (`~> 0.10`). Load query helpers only
(`require "recording_studio_trashable/query"`; Gemfile `require: false` when
Bundler would auto-require the gem). Do not load the full Trashable engine for
these Oauth call sites.

Oauth Access grant voids and kept/trashed recording lookups use Trashable
sibling APIs (`void_recording!`, `recording_studio_trashable_kept?` /
`recording_studio_trashable_trashed?`, additive
`recording_studio_trashable_kept_sql`). Oauth does not use
`recording_studio_trashable_active` for those lookups: that scope unscopes
`trashed_at` first and is not identical to main's `where(trashed_at: nil)`.
Hosts that already have `trashed_at` on recordings do not need Trashable UI
migrations for these call sites.

## 0.9.0

No migration. Install Oauth `0.9.0` and add `recording_studio_cache` at tag `v0.5.0`.

`/register` still rate-limits per IP with `config.self_registered_apps_per_minute`
(`0` / blank / nil still disables). The limiter is now
`RecordingStudioCache::RateLimiter` behind the same `RegisterRateLimit` API.
Cache keys stay `recording_studio_oauth/register/<IP>`. Cache connection / IO
errors still raise.


## 0.8.0

No migration. Install Oauth `0.8.0` and add `recording_studio_metrics` at tag `v0.2.0`.

This gem registers OAuth metrics. The host exposes them once:

```ruby
RecordingStudioMetrics::Api.register!(api: :operations)
```

Staff with AdminRoot `:view` can read them on the operations API. A public token or a non-admin operations token is denied.

## 0.7.0

No migration. Hosts can translate Connect and connected-apps copy.

Copy `recording_studio.oauth.*` from `config/locales/en.yml` into host locale files. The gem ships English only. Do not add Recording Studio Internationalization to this gem — add it on the host if you want a language selector.

Arguments and config that pass copy still win. Client app names, descriptions, workspace titles, and other stored data stay untranslated. Role labels look up `recording_studio.oauth.roles.<name>` and fall back to humanize.

Staff Registered-app admin, OAuth protocol error codes, and JSON `error` / `error_description` stay English.

## 0.6.3

No host code change for public Connect or public MCP. Named APIs now allow the MCP identifier as `resource`.

Ops MCP clients (ChatGPT Connect included) must send `resource` of the MCP URL:

`https://<host>/recording_studio_mcp/apis/operations`

Authorize stays `/recording_studio_oauth/apis/operations/oauth/authorize`. Token stays `/recording_studio_api/apis/operations/oauth/token`. A present `resource` that is not in that named registry is still `invalid_target`. Omit `resource` as before.

`GET /.well-known/oauth-protected-resource/recording_studio_mcp/apis/operations` is that identifier. `authorization_servers` is `/recording_studio_oauth/apis/operations`.

## 0.6.2

No host code change for public Connect. New apps still default to the public named API.

To register a staff operations app:

1. Define `config.api :operations` on Recording Studio API.
2. Create the Registered App with API set to Operations (`api_key: "operations"`). That string is the named API label, not a secret.
3. Connect at `/recording_studio_oauth/apis/operations/oauth/authorize`. Staff Admin appears on the list for people who already have Admin access. Public apps still skip it.

## 0.6.0

Run the new migration after you pull this version.

```bash
bin/rails generate recording_studio_oauth:migrations
bin/rails db:migrate
```

Hosts that already call `ProtectedResourceRegistry.draw_origin_well_known(self)` get RFC 8414 path insertion on the next boot. `GET /.well-known/oauth-authorization-server/recording_studio_oauth` returns metadata whose `issuer` is `https://<host>/recording_studio_oauth`. Keep that helper. Do not add OpenID Connect discovery.

Self-registered apps stay off. MCP Inspector and similar clients need:

```ruby
RecordingStudioOauth.configure do |config|
  config.allow_self_registered_apps = true
end
```

That advertises `registration_endpoint` and accepts `POST /recording_studio_oauth/register`. Dummy sets this on. `config.allow_registration` is still only the starting signup flag on a new app.

Optional: `config.self_registered_apps_per_minute` (default 10) rate-limits `/register` per IP. Set `0` to turn the limit off.

Registration does not grant access. People still Connect. Staff revoke a self-registered app from Registered apps.

Re-consent no longer revokes live tokens. ChatGPT and other clients that keep an old refresh token after a second Connect will not void the new pair. Replay of a rotated refresh token still voids the grant.

## 0.5.6

No host code change. Recording Studio API may be 0.5.2 through 0.6. Pin `>= 0.5.2, < 0.7`. Dummy uses `v0.6.0`. Connect, token exchange, and grant hooks stay the same. API 0.6's optional `progress_reporter` is unused here.

## 0.5.5

Pin Accessible `~> 0.11` and match dummy tags for Admin, Attachable, Site Settings, and Root Switchable as in `MIGRATION_NOTES.md`. Run new Accessible and Attachable dummy migrations on hosts that copy engine migrations into the app. Access roles are strings (`view`, `edit`, `admin`). Dummy grants go through Accessible services.

## 0.5.3

Run the new migration after you pull this version.

```bash
bin/rails generate recording_studio_oauth:migrations
bin/rails db:migrate
```

On each Registered App that should check a channel session token, turn on Token verification and set Channel, Who the token is for, and Session token secret. Who the token is for is the channel's own app id. It is not the `rsoauth_oc_…` Registered App id. Turning Token verification off clears those three.

Hosts call `RecordingStudioOauth.verify_session_token`, read claims themselves, then call `RecordingStudioOauth.record_external_install` with `provider` and `external_id`. An install row can exist before merchant Connect. Bind `root_recording` and `connected_by` only when Connect finishes.

See `docs/session-tokens.md`.

## 0.5.2

No host steps. The create and edit forms put Allow registration above Use central relay with the same gap as the other fields.

## 0.5.1

Set the starting value for a new app in `config/initializers/recording_studio_oauth.rb`:

```ruby
RecordingStudioOauth.configure do |config|
  config.allow_registration = false
end
```

`false` keeps the next app closed. `true` checks Allow registration on the next app you create. Apps that already exist keep the flag they have. Changing this setting does not rewrite them.

Each app still has its own Allow registration checkbox. Connect options still uses that checkbox.

The Registration page and the Registration button on Registered apps are gone.

Run the migration that drops `recording_studio_oauth_registration_settings`:

```bash
bin/rails generate recording_studio_oauth:migrations
bin/rails db:migrate
```

## 0.5.0

Run the new migration after you pull this version.

```bash
bin/rails generate recording_studio_oauth:migrations
bin/rails db:migrate
```

Existing Registered Apps get Allow registration off. The site choice also starts off, so a new app stays off until staff turn the site choice on or check the box on that app.

In Admin, open Registered apps and choose Registration. That checkbox is the starting value for the next app you create. Each app still has its own Allow registration checkbox. Connect options uses the app checkbox.

A WordPress plugin can ask this host, with no login:

```text
GET /recording_studio_oauth/connect/options?client_id=<RECORDING_STUDIO_CLIENT_ID>
```

When that app allows registration the body is:

```json
{ "registration": true, "registration_url": "https://<host>/users/sign_up" }
```

When it does not, or the client id is unknown, the body is:

```json
{ "registration": false }
```

`registration_url` is left out when `registration` is false. The default path is `/users/sign_up`, the Users signup page this dummy mounts with Devise. If your host mounts signup somewhere else, set `config.registration_path`. If the public host differs from the request host, set `config.public_origin` and the absolute URL uses that origin.

This gem does not change the WordPress plugin, and it does not send someone from signup back into Connect.

See `docs/connect-options.md`.

## 0.4.2

No host steps. On the Registered App create and edit forms, **Exact return URLs** sits below **Allowed return patterns** with the same gap as the other fields.

## 0.4.1

No host steps. On the Registered App create and edit forms, **Create app** and **Save** sit under **Use central relay**.

## 0.4.0

`/recording_studio_oauth/wordpress/connect` and `/recording_studio_oauth/wordpress/callback` are gone. Nothing redirects from them.

`RecordingStudioOauth.wordpress_relay_connect_url` and `wordpress_relay_callback_url` are gone. Use `central_relay_connect_url(base_url:)` and `central_relay_callback_url(base_url:)`.

To keep a WordPress app on the central relay:

1. Set the Registered App redirect URI to `https://<your-host>/recording_studio_oauth/callback`.
2. Turn on Use central relay.
3. Add this allowed return pattern, one line:

```text
https://*/wp-admin/admin-post.php?action=recording_studio_oauth_callback
```

4. Point the client at `https://<your-host>/recording_studio_oauth/connect` with `client_id`, `return_to`, `state`, and PKCE S256.
5. On token exchange, send the fixed callback as `redirect_uri`.

Existing apps stay off the relay, so their current redirect URI list still works. The WordPress plugin template still calls the old paths until that repo is updated. This gem does not change it.

See `docs/central-connect-relay.md`.

## 0.3.0

No change for hosts that do not run WordPress Connect.

To share one WordPress Registered App across many sites:

1. Register one public app named WordPress, or keep the name you already use.
2. Set its redirect URI to `https://<your-host>/recording_studio_oauth/wordpress/callback`. Use `RecordingStudioOauth.wordpress_relay_callback_url(base_url:)` if you seed the app.
3. Point the WordPress plugin at `https://<your-host>/recording_studio_oauth/wordpress/connect` with `client_id`, `return_to`, `state`, and PKCE S256.
4. On token exchange, send that same relay callback as `redirect_uri`. Do not send the WordPress admin-post URL.

`return_to` must be the site's `admin-post.php?action=recording_studio_oauth_callback` URL. Extra query keys are rejected. The plugin Settings UI and ZIP client id stay in the WordPress plugin repo.

0.4.0 removes these paths. Follow the 0.4.0 section.

## 0.2.2

No host code change. A public app created in Registered Apps (`api_key` defaults to `public`) can exchange an authorization code, and refresh the issued tokens, on a named API token URL such as `/recording_studio_api/apis/wp_plugin_demo/oauth/token`. Confidential clients still have to match that API.

WordPress Connect still cannot call `/recording_studio_api/apis/wp_plugin_demo/v1/...` with that bearer until Recording Studio API accepts a public Oauth client on a named resource path. Do not remove the `api_key=wp_plugin_demo` seed until that API change lands.

## 0.2.1

No host code change. Connect and Cancel on the permission screen submit as a full page navigation so an off-host `redirect_uri` is not fetched by Turbo Drive. Workspace list GET links stay on Turbo.

## 0.2.0

Protected resource identities are a registry. The public authorization server advertises the API path and the MCP mount. Tokens stay unbound `rsoauth_at_` bearers.

### Origin well-known

`GET /.well-known/oauth-protected-resource` on the host origin no longer returns the API document. That URL is 404 unless you set `register_origin_as_protected_resource = true`. ChatGPT and API clients keep using `/recording_studio_oauth/.well-known/oauth-protected-resource`.

Draw the origin path-inserted routes in the host:

```ruby
RecordingStudioOauth::ProtectedResourceRegistry.draw_origin_well_known(self)
```

That serves `/.well-known/oauth-protected-resource/recording_studio_mcp` and `/.well-known/oauth-protected-resource/recording_studio_api/api`.

The install generator adds this call. Existing hosts need it in `config/routes.rb`.

### Config

New keys on `RecordingStudioOauth.configuration`:

- `mcp_mount_path`, default `/recording_studio_mcp`
- `register_origin_as_protected_resource`, default `false`
- `extra_protected_resource_paths`, default `[]`
- `public_origin`, optional. Token-time `resource` checks use this host when there is no request.

### Authorize and token

A present `resource` parameter must match a registry entry. Unknown values return `invalid_target`. You can still omit the parameter. The value is not stored on codes, grants, or tokens. `TokenAuthenticator` is unchanged.

### MCP 401

This gem does not change RecordingStudio_MCP. Point `WWW-Authenticate` `resource_metadata` at the MCP well-known URL. See README.

## 0.1.0

First release. There is no previous version to upgrade from.

Add `recording_studio_oauth` to the host Gemfile, run the install and migrations generators, and allow `RecordingStudioOauth::OauthAuthorization` in Accessible `access_actor_types`.

Pin Recording Studio API to `~> 0.5.2`. Boot calls `RecordingStudioApi.register_oauth_grant` for `authorization_code` and `refresh_token`, and `RecordingStudioApi.register_token_authenticator` for `rsoauth_at_` bearer tokens. Those methods are required. Keep the API engine as the token URL. Do not add a second `/oauth/token` in this gem.
