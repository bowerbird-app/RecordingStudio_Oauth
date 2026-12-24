# frozen_string_literal: true

require "test_helper"

class ConfigurationTest < Minitest::Test
  def setup
    @configuration = RecordingStudioOauth::Configuration.new
  end

  def test_defaults
    assert_equal :authenticate_user!, @configuration.authentication_method
    assert_equal :current_user, @configuration.current_actor_method
    assert_equal ["AdminRoot"], @configuration.admin_root_recordable_type_names
    assert_equal ["Workspace"], @configuration.connectable_root_recordable_type_names
    assert_equal "/recording_studio_api", @configuration.api_mount_path
    assert_equal "/recording_studio_oauth", @configuration.engine_mount_path
    assert_equal "/recording_studio_mcp", @configuration.mcp_mount_path
    assert_equal false, @configuration.register_origin_as_protected_resource
    assert_equal [], @configuration.extra_protected_resource_paths
    assert_nil @configuration.public_origin
    assert_equal "/users/sign_up", @configuration.registration_path
    refute @configuration.allow_registration?
    refute @configuration.allow_self_registered_apps?
    assert_equal [], @configuration.allowed_custom_redirect_schemes
    assert_equal 10, @configuration.self_registered_apps_per_minute
    assert_equal "view", @configuration.default_consent_role
    assert_nil @configuration.layout
    assert_instance_of RecordingStudio::Hooks, @configuration.hooks
  end

  def test_layout_accepts_nil_string_false_and_keyword_callable
    @configuration.layout = nil
    assert_nil @configuration.layout

    @configuration.layout = "admin"
    assert_equal "admin", @configuration.layout

    @configuration.layout = false
    assert_equal false, @configuration.layout

    @configuration.layout = ->(controller:) { controller == :host ? "admin" : nil }
    assert_equal "admin", RecordingStudio::Layout.resolve(@configuration.layout, controller: :host)
    assert_nil RecordingStudio::Layout.resolve(@configuration.layout, controller: :other)
  end

  def test_layout_rejects_invalid_values
    assert_raises(ArgumentError) { @configuration.layout = 1 }
    assert_raises(ArgumentError) { @configuration.layout = "" }
    assert_raises(ArgumentError) { @configuration.layout = ->(controller) { controller } }
  end

  def test_allow_registration_casts_boolean_values
    @configuration.allow_registration = "false"
    refute @configuration.allow_registration?

    @configuration.allow_registration = "1"
    assert @configuration.allow_registration?

    @configuration.merge!("allow_registration" => "0")
    refute @configuration.allow_registration?

    @configuration.merge!(allow_registration: true)
    assert @configuration.allow_registration?

    @configuration.allow_self_registered_apps = "false"
    refute @configuration.allow_self_registered_apps?

    @configuration.merge!(allow_self_registered_apps: true)
    assert @configuration.allow_self_registered_apps?
  end

  def test_default_consent_role_accepts_role_names_and_highest
    @configuration.default_consent_role = :edit
    assert_equal "edit", @configuration.default_consent_role

    @configuration.default_consent_role = "admin"
    assert_equal "admin", @configuration.default_consent_role

    @configuration.default_consent_role = :highest
    assert_equal "highest", @configuration.default_consent_role

    @configuration.default_consent_role = "highest"
    assert_equal "highest", @configuration.default_consent_role

    @configuration.merge!(default_consent_role: :view)
    assert_equal "view", @configuration.default_consent_role
  end

  def test_default_consent_role_rejects_invalid_values
    error = assert_raises(ArgumentError) { @configuration.default_consent_role = "owner" }
    assert_match(/default_consent_role must be "highest" or one of/, error.message)

    assert_raises(ArgumentError) { @configuration.default_consent_role = nil }
    assert_raises(ArgumentError) { @configuration.default_consent_role = "" }
    assert_raises(ArgumentError) { @configuration.default_consent_role = "EDIT" }
    assert_equal "view", @configuration.default_consent_role
  end

  def test_allowed_custom_redirect_schemes_normalizes_and_uniques
    @configuration.allowed_custom_redirect_schemes = [" GROKBOT ", :cursor, "grokbot", ""]
    assert_equal %w[grokbot cursor], @configuration.allowed_custom_redirect_schemes

    @configuration.merge!(allowed_custom_redirect_schemes: %w[cursor grokbot])
    assert_equal %w[cursor grokbot], @configuration.allowed_custom_redirect_schemes

    @configuration.allowed_custom_redirect_schemes = nil
    assert_equal [], @configuration.allowed_custom_redirect_schemes
  end

  def test_allowed_custom_redirect_schemes_rejects_dangerous_and_invalid_values
    @configuration.allowed_custom_redirect_schemes = %w[grokbot]

    %w[http https javascript data file vbscript blob about HTTP].each do |scheme|
      error = assert_raises(ArgumentError) { @configuration.allowed_custom_redirect_schemes = [scheme] }
      assert_match(/cannot include/, error.message)
    end
    assert_equal %w[grokbot], @configuration.allowed_custom_redirect_schemes

    assert_raises(ArgumentError) { @configuration.allowed_custom_redirect_schemes = ["1bad"] }
    assert_raises(ArgumentError) { @configuration.allowed_custom_redirect_schemes = ["has space"] }
    assert_raises(ArgumentError) { @configuration.allowed_custom_redirect_schemes = ["foo_bar"] }
    assert_equal %w[grokbot], @configuration.allowed_custom_redirect_schemes
  end

  def test_merge_updates_known_attributes
    @configuration.merge!(api_mount_path: "/api", authentication_method: :authenticate_person!)

    assert_equal "/api", @configuration.api_mount_path
    assert_equal :authenticate_person!, @configuration.authentication_method
  end

  def test_merge_ignores_unknown_keys
    @configuration.merge!(unknown_key: "ignored", api_mount_path: "/ok")

    refute_respond_to @configuration, :unknown_key
    assert_equal "/ok", @configuration.api_mount_path
  end

  def test_merge_with_non_enumerable_is_noop
    original = @configuration.to_h

    @configuration.merge!(nil)

    assert_equal original.fetch(:api_mount_path), @configuration.api_mount_path
  end

  def test_merge_accepts_string_keys
    @configuration.merge!("api_mount_path" => "/from-string")

    assert_equal "/from-string", @configuration.api_mount_path
  end

  def test_to_h_reports_registered_hook_counts
    @configuration.hooks.before_initialize { nil }
    @configuration.hooks.before_initialize { nil }
    @configuration.hooks.after_service { nil }

    result = @configuration.to_h

    assert_equal 2, result.fetch(:hooks_registered).fetch(:before_initialize)
    assert_equal 1, result.fetch(:hooks_registered).fetch(:after_service)
    assert_equal "/recording_studio_mcp", result.fetch(:mcp_mount_path)
    assert_equal false, result.fetch(:register_origin_as_protected_resource)
    assert_equal [], result.fetch(:extra_protected_resource_paths)
    assert_nil result.fetch(:public_origin)
    assert_equal "/users/sign_up", result.fetch(:registration_path)
    assert_equal false, result.fetch(:allow_registration)
    assert_equal false, result.fetch(:allow_self_registered_apps)
    assert_equal [], result.fetch(:allowed_custom_redirect_schemes)
    assert_equal 10, result.fetch(:self_registered_apps_per_minute)
    assert_equal "view", result.fetch(:default_consent_role)
  end

  def test_configure_without_block_is_safe
    RecordingStudioOauth.configure

    assert_kind_of RecordingStudioOauth::Configuration, RecordingStudioOauth.configuration
  end
end
