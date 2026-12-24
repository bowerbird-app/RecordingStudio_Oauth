# frozen_string_literal: true

require "test_helper"

class AdminDefinitionsTest < Minitest::Test
  def test_registered_apps_screen_has_new_app_button
    admin = File.read(File.expand_path("../lib/recording_studio_oauth/admin.rb", __dir__))

    assert_includes admin, "button :new"
    assert_includes admin, 'text: "New app"'
    refute_includes admin, "style: :primary"
    assert_includes admin, "filter_presentation :inline"
    assert_includes admin, "new_oauth_client_path"
    assert_includes admin, "class OauthConnectionsScreen"
    assert_includes admin, 'key "oauth_connections"'
    assert_includes admin, "column :self_registered"
    assert_includes admin, "column :api_key"
    assert_includes admin, "filter :source"
    assert_includes admin, "filter :status"
    assert_includes admin, "filter :api"
    refute_includes admin, "button :registration"
    refute_includes admin, "class ConfigSection"
    refute_includes admin, "registration_setting"
    refute_includes admin, "RegistrationSetting"
    assert_includes admin, "class OauthClientsResource"
    assert_includes admin, "action :create"
    assert_includes admin, "register_resource(OauthClientsResource)"
    charts = File.read(File.expand_path("../lib/recording_studio_oauth/admin/metric_chart_widgets.rb", __dir__))

    assert_includes admin, "oauth.self_registered_over_time"
    assert_includes admin, "oauth.granted_over_time"
    assert_includes admin, "oauth.revoked_over_time"
    assert_includes charts, "RecordingStudioMetrics::Admin.chart_series"
    refute_includes charts, "format_point"
    refute_includes charts, "format_series"
    assert_includes charts, "OauthClient.active.where(self_registered: true)"
    assert_includes charts, "30.days.ago"
    assert_includes charts, "xaxis: { labels: { show: false } }"
    assert_includes admin, "link :connections"
    assert_includes admin, 'text: "View apps"'
    assert_includes admin, 'text: "View connections"'
    assert_includes admin, "style: :secondary"
    refute_includes admin, "Revoke an app to stop new connections."
    active_connections = admin[admin.index("ActiveConnectionsWidget")...admin.index("class OauthAppsSection")]
    assert_includes active_connections, 'admin_screen_path("oauth_clients")'
    refute_includes active_connections, "oauth_connections"
  end

  def test_secret_column_uses_admin_badge_and_tooltip
    column = RecordingStudioOauth::Admin::OauthClientsScreen.table_value.columns.find { |item| item.key == :confidential }

    assert_equal :badge, column.display
    assert_equal "Secret", column.title

    public_row = client_row(confidential: false)

    assert_equal "Public", column.cell(public_row, nil)
    assert_equal({ text: "Public", style: :default, size: :sm }, column.display_options_for(public_row, nil, "Public"))
    assert_equal "Cannot hide a password. No secret. Uses PKCE.", column.tooltip_for(public_row, nil)

    secret_row = client_row(confidential: true)

    assert_equal "Has a secret", column.cell(secret_row, nil)
    assert_equal({ text: "Has a secret", style: :info, size: :sm }, column.display_options_for(secret_row, nil, "Has a secret"))
    assert_equal "Lives on a server. Proves itself with a secret.", column.tooltip_for(secret_row, nil)
  end

  def test_source_column_marks_self_registered_apps
    column = RecordingStudioOauth::Admin::OauthClientsScreen.table_value.columns.find { |item| item.key == :self_registered }

    assert_equal :badge, column.display
    assert_equal "Source", column.title

    staff_row = client_row(self_registered: false)

    assert_equal "Staff", column.cell(staff_row, nil)
    assert_equal({ text: "Staff", style: :default, size: :sm }, column.display_options_for(staff_row, nil, "Staff"))
    assert_equal "Someone on staff added this app.", column.tooltip_for(staff_row, nil)

    self_registered_row = client_row(self_registered: true)

    assert_equal "Self-registered", column.cell(self_registered_row, nil)
    assert_equal({ text: "Self-registered", style: :info, size: :sm }, column.display_options_for(self_registered_row, nil, "Self-registered"))
    assert_equal "This app signed itself up. Connecting still needs a person.", column.tooltip_for(self_registered_row, nil)
  end

  def test_api_column_shows_named_api_label
    column = RecordingStudioOauth::Admin::OauthClientsScreen.table_value.columns.find { |item| item.key == :api_key }

    assert_equal "API", column.title

    public_row = client_row(api_key: "public")

    assert_equal "Public", column.cell(public_row, nil)
    assert_equal "Named API this app uses. A label, not a secret.", column.tooltip_for(public_row, nil)

    operations_row = client_row(api_key: "operations")

    assert_equal "Operations", column.cell(operations_row, nil)
  end

  def test_status_column_uses_admin_badge_without_tooltip
    column = RecordingStudioOauth::Admin::OauthClientsScreen.table_value.columns.find { |item| item.key == :revoked_at }

    assert_equal :badge, column.display
    assert_equal "Status", column.title

    active_row = client_row(revoked: false)

    assert_equal "Active", column.cell(active_row, nil)
    assert_equal({ text: "Active", style: :success, size: :sm }, column.display_options_for(active_row, nil, "Active"))
    assert_nil column.tooltip_for(active_row, nil)

    revoked_row = client_row(revoked: true)

    assert_equal "Revoked", column.cell(revoked_row, nil)
    assert_equal({ text: "Revoked", style: :danger, size: :sm }, column.display_options_for(revoked_row, nil, "Revoked"))
    assert_nil column.tooltip_for(revoked_row, nil)
  end

  def test_admin_create_is_owned_by_this_gem
    controller = File.read(File.expand_path("../app/controllers/recording_studio_oauth/admin/oauth_clients_controller.rb", __dir__))
    routes = File.read(File.expand_path("../config/routes.rb", __dir__))
    engine = File.read(File.expand_path("../lib/recording_studio_oauth/engine.rb", __dir__))

    assert_includes controller, "include RecordingStudioAdmin::AdminActionAuditing"
    assert_includes controller, "authorize_resource!"
    assert_includes controller, "perform_recording_studio_admin_action!"
    assert_includes controller, "Services::CreateOauthClient.call"
    assert_includes controller, "flash[:oauth_client_secret]"
    refute_includes controller, "Pundit"
    refute_includes controller, "Doorkeeper"
    refute_includes controller, "layout \"recording_studio_oauth/authorization\""
    assert_includes routes, "resources :oauth_clients, only: %i[new create show edit update]"
    refute_includes routes, "registration_setting"
    assert_includes engine, "create_oauth_client"
  end

  def test_admin_new_and_credentials_views_use_flatpack_and_default_layout
    new_view = File.read(File.expand_path("../app/views/recording_studio_oauth/admin/oauth_clients/new.html.erb", __dir__))
    form = File.read(File.expand_path("../app/views/recording_studio_oauth/admin/oauth_clients/_form.html.erb", __dir__))
    show_view = File.read(File.expand_path("../app/views/recording_studio_oauth/admin/oauth_clients/show.html.erb", __dir__))

    assert_includes form, "FlatPack::TextInput::Component"
    assert_includes form, "FlatPack::TextArea::Component"
    assert_includes form, "FlatPack::Select::Component"
    assert_includes form, "FlatPack::Checkbox::Component"
    assert_includes form, "FlatPack::Tooltip::Component"
    assert_includes new_view, 'submit_text: "Create app"'
    assert_includes form, 'label: "Name"'
    assert_includes form, 'label: "Redirect URLs"'
    assert_includes form, "allowed_custom_redirect_schemes"
    assert_includes form, "redirect_uris_help"
    assert_includes form, 'label: "Secret"'
    assert_includes form, 'label: "API"'
    assert_includes form, "oauth_client[api_key]"
    assert_includes form, "help_text: named_api_hint"
    assert_includes form, "A label, not a secret"
    assert_includes form, 'label: "Use central relay"'
    assert_includes form, 'label: "Allow registration"'
    assert_includes form, 'label: "Token verification"'
    assert_includes form, 'label: "Channel"'
    assert_includes form, 'label: "Who the token is for"'
    assert_includes form, 'label: "Session token secret"'
    assert_includes form, 'label: "Plugin key"'
    assert_includes form, "oauth_client[plugin_key]"
    refute_includes form, "Card::Component"
    refute_includes form, "max-w-sm"
    refute_includes new_view, "Card::Component"
    refute_includes new_view, "max-w-sm"
    assert_includes show_view, "quick_copy: true"
    assert_includes show_view, 'label: "API"'
    assert_includes show_view, 'label: "Plugin key"'
    assert_includes show_view, "A label, not a secret"
    assert_includes show_view, 'register_page_nav "Edit"'
    refute_includes show_view, 'register_page_nav "Edit app"'
    refute_includes show_view, 'register_page_nav "Done"'
    assert_includes new_view, "nav.with_back"
    assert_includes new_view, "nav.with_close"
    refute_includes new_view, "back_href:"
    refute_includes new_view, "anchor_href:"
    assert_includes show_view, "nav.with_back"
    assert_includes show_view, "nav.with_close"
    refute_includes show_view, "back_href:"
    refute_includes show_view, "anchor_href:"
    assert_includes show_view, 'text: "Done"'
    assert_includes show_view, "style: :primary"
    refute_includes show_view, "PageTitle::Component"
    refute_includes show_view, "oauth_client_secret_digest"
    refute_includes show_view, "authorization"
  end

  private

  def client_row(confidential: false, revoked: false, self_registered: false, api_key: "public")
    Object.new.tap do |row|
      row.define_singleton_method(:confidential?) { confidential }
      row.define_singleton_method(:revoked?) { revoked }
      row.define_singleton_method(:self_registered?) { self_registered }
      row.define_singleton_method(:api_key) { api_key }
    end
  end
end
