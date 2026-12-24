# frozen_string_literal: true

module RecordingStudioOauth
  class Configuration
    attr_accessor :authentication_method,
                  :current_actor_method,
                  :admin_root_recordable_type_names,
                  :connectable_root_recordable_type_names,
                  :authorization_code_ttl,
                  :access_token_ttl,
                  :refresh_token_ttl,
                  :api_mount_path,
                  :engine_mount_path,
                  :mcp_mount_path,
                  :register_origin_as_protected_resource,
                  :extra_protected_resource_paths,
                  :public_origin,
                  :registration_path,
                  :self_registered_apps_per_minute
    attr_reader :allow_registration,
                :allow_self_registered_apps,
                :allowed_custom_redirect_schemes,
                :default_consent_role,
                :hooks,
                :layout

    CUSTOM_REDIRECT_SCHEME_FORMAT = /\A[a-z][a-z0-9+.-]*\z/
    RESERVED_CUSTOM_REDIRECT_SCHEMES = %w[http https javascript data file vbscript blob about].freeze

    def initialize
      @authentication_method = :authenticate_user!
      @current_actor_method = :current_user
      @admin_root_recordable_type_names = ["AdminRoot"]
      @connectable_root_recordable_type_names = ["Workspace"]
      @authorization_code_ttl = 10.minutes
      @access_token_ttl = 1.hour
      @refresh_token_ttl = 30.days
      @api_mount_path = "/recording_studio_api"
      @engine_mount_path = "/recording_studio_oauth"
      @mcp_mount_path = "/recording_studio_mcp"
      @register_origin_as_protected_resource = false
      @extra_protected_resource_paths = []
      @public_origin = nil
      @registration_path = "/users/sign_up"
      @layout = nil
      @allow_registration = false
      @allow_self_registered_apps = false
      @allowed_custom_redirect_schemes = []
      @self_registered_apps_per_minute = 10
      @default_consent_role = "view"
      @hooks = RecordingStudio::Hooks.new
    end

    def layout=(value)
      @layout = RecordingStudio::Layout.accept(value)
    end

    def allow_registration=(value)
      @allow_registration = ActiveModel::Type::Boolean.new.cast(value) == true
    end

    def allow_registration?
      allow_registration == true
    end

    def allow_self_registered_apps=(value)
      @allow_self_registered_apps = ActiveModel::Type::Boolean.new.cast(value) == true
    end

    def allow_self_registered_apps?
      allow_self_registered_apps == true
    end

    def allowed_custom_redirect_schemes=(value)
      @allowed_custom_redirect_schemes = normalize_allowed_custom_redirect_schemes(value)
    end

    def default_consent_role=(value)
      @default_consent_role = DefaultConsentRole.normalize(value)
    end

    def to_h
      connection_settings.merge(mount_settings, registration_settings, hooks_registered: registered_hook_counts)
    end

    def merge!(hash)
      return unless hash.respond_to?(:each)

      hash.each do |k, v|
        key = k.to_s
        setter = "#{key}="
        public_send(setter, v) if respond_to?(setter)
      end
    end

    private

    def connection_settings
      {
        authentication_method: authentication_method,
        current_actor_method: current_actor_method,
        admin_root_recordable_type_names: admin_root_recordable_type_names,
        connectable_root_recordable_type_names: connectable_root_recordable_type_names,
        authorization_code_ttl: authorization_code_ttl,
        access_token_ttl: access_token_ttl,
        refresh_token_ttl: refresh_token_ttl,
        default_consent_role: default_consent_role,
        layout: layout
      }
    end

    def mount_settings
      {
        api_mount_path: api_mount_path,
        engine_mount_path: engine_mount_path,
        mcp_mount_path: mcp_mount_path,
        register_origin_as_protected_resource: register_origin_as_protected_resource,
        extra_protected_resource_paths: extra_protected_resource_paths
      }
    end

    def registration_settings
      {
        public_origin: public_origin,
        registration_path: registration_path,
        allow_registration: allow_registration?,
        allow_self_registered_apps: allow_self_registered_apps?,
        allowed_custom_redirect_schemes: allowed_custom_redirect_schemes,
        self_registered_apps_per_minute: self_registered_apps_per_minute
      }
    end

    def normalize_allowed_custom_redirect_schemes(value)
      schemes = Array(value).map { |item| item.to_s.strip.downcase }.uniq
      schemes.reject!(&:empty?)
      schemes.each { |scheme| validate_custom_redirect_scheme!(scheme) }
      schemes
    end

    def validate_custom_redirect_scheme!(scheme)
      raise ArgumentError, "allowed_custom_redirect_schemes entries must be RFC 3986 schemes" unless CUSTOM_REDIRECT_SCHEME_FORMAT.match?(scheme)
      raise ArgumentError, "allowed_custom_redirect_schemes cannot include #{scheme}" if RESERVED_CUSTOM_REDIRECT_SCHEMES.include?(scheme)
    end

    def registered_hook_counts
      hooks.instance_variable_get(:@registry).transform_values(&:size)
    end
  end
end
