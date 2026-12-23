# frozen_string_literal: true

require "test_helper"
require "active_support/concern"

unless defined?(RecordingStudioOauth::OauthAuthorization)
  module RecordingStudioOauth
    class OauthAuthorization
      RANKS = { "view" => 0, "edit" => 1, "admin" => 2 }.freeze

      def self.role_names
        RANKS.keys
      end

      def self.role_rank(role)
        RANKS[role.to_s]
      end

      def self.role_at_or_below?(requested, current)
        requested_rank = role_rank(requested)
        current_rank = role_rank(current)
        requested_rank.present? && current_rank.present? && requested_rank <= current_rank
      end
    end
  end
end

require File.expand_path("../app/controllers/recording_studio_oauth/concerns/connect_roles.rb", __dir__)

class ConnectRolesHost
  def self.helper_method(*)
    nil
  end

  include RecordingStudioOauth::Concerns::ConnectRoles

  attr_reader :params

  def initialize(role_options, params = {})
    @role_options = role_options
    @params = params
  end

  def resolved_default_consent_role
    send(:default_consent_role)
  end

  def resolved_consent_role_value
    send(:consent_role_value)
  end
end

class ConnectRolesTest < Minitest::Test
  ADMIN_OPTIONS = [%w[View view], %w[Edit edit], %w[Admin admin]].freeze
  EDIT_OPTIONS = [%w[View view], %w[Edit edit]].freeze
  VIEW_OPTIONS = [%w[View view]].freeze

  def setup
    @previous_default_consent_role = RecordingStudioOauth.configuration.default_consent_role
  end

  def teardown
    RecordingStudioOauth.configuration.default_consent_role = @previous_default_consent_role
  end

  def test_unconfigured_default_stays_view
    host = ConnectRolesHost.new(ADMIN_OPTIONS)

    assert_equal "view", host.resolved_default_consent_role
  end

  def test_edit_default_clamps_to_the_member_ceiling
    RecordingStudioOauth.configuration.default_consent_role = "edit"

    assert_equal "edit", ConnectRolesHost.new(ADMIN_OPTIONS).resolved_default_consent_role
    assert_equal "edit", ConnectRolesHost.new(EDIT_OPTIONS).resolved_default_consent_role
    assert_equal "view", ConnectRolesHost.new(VIEW_OPTIONS).resolved_default_consent_role
  end

  def test_highest_default_follows_each_member_ceiling
    RecordingStudioOauth.configuration.default_consent_role = :highest

    assert_equal "admin", ConnectRolesHost.new(ADMIN_OPTIONS).resolved_default_consent_role
    assert_equal "edit", ConnectRolesHost.new(EDIT_OPTIONS).resolved_default_consent_role
    assert_equal "view", ConnectRolesHost.new(VIEW_OPTIONS).resolved_default_consent_role
  end

  def test_empty_role_options_fall_back_to_view
    RecordingStudioOauth.configuration.default_consent_role = "highest"

    assert_equal "view", ConnectRolesHost.new([]).resolved_default_consent_role
  end

  def test_unallowed_query_role_falls_back_to_the_default
    RecordingStudioOauth.configuration.default_consent_role = "edit"
    host = ConnectRolesHost.new(EDIT_OPTIONS, { role: "admin" })

    assert_equal "edit", host.resolved_consent_role_value
  end

  def test_allowed_query_role_is_kept
    host = ConnectRolesHost.new(ADMIN_OPTIONS, { role: "edit" })

    assert_equal "edit", host.resolved_consent_role_value
  end
end
