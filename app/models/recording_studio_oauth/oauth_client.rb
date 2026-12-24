# frozen_string_literal: true

module RecordingStudioOauth
  class OauthClient < ApplicationRecord
    PUBLIC_AUTH_METHOD = "none"
    SECRET_AUTH_METHODS = %w[client_secret_basic client_secret_post].freeze
    AUTH_METHODS = (SECRET_AUTH_METHODS + [PUBLIC_AUTH_METHOD]).freeze
    PLUGIN_KEY_FORMAT = /\A[a-z][a-z0-9_]{0,63}\z/

    self.table_name = "recording_studio_oauth_clients"

    has_many :authorizations,
             class_name: "RecordingStudioOauth::OauthAuthorization",
             dependent: :destroy,
             inverse_of: :oauth_client
    has_many :external_installs,
             class_name: "RecordingStudioOauth::ExternalInstall",
             dependent: :destroy,
             inverse_of: :oauth_client

    before_validation :assign_client_id, on: :create
    before_validation :assign_token_endpoint_auth_method, on: :create
    before_validation :normalize_session_token_fields
    before_validation :normalize_plugin_key_value

    validates :name, presence: true
    validates :client_id, presence: true, uniqueness: true
    validates :api_key, presence: true, inclusion: { in: ->(_) { RecordingStudioOauth::Integration.api_names } }
    validates :redirect_uris, presence: true
    validates :token_endpoint_auth_method,
              presence: true,
              inclusion: { in: AUTH_METHODS }
    validates :plugin_key,
              format: {
                with: PLUGIN_KEY_FORMAT,
                message: "must start with a letter and use only lowercase letters, digits, and underscores"
              },
              length: { maximum: 64 },
              allow_nil: true
    validate :redirect_uris_must_be_absolute
    validate :return_lists_are_strings
    validate :exact_return_urls_must_be_absolute
    validate :allowed_return_patterns_must_be_valid
    validate :central_relay_has_a_return_rule
    validate :confidential_clients_require_secret_digest
    validate :api_key_must_not_change, on: :update

    scope :active, -> { where(revoked_at: nil) }
    scope :for_plugin_key, ->(key) { where(plugin_key: normalize_plugin_key(key)) }

    def self.normalize_plugin_key(value)
      value.to_s.strip.downcase.presence
    end

    def public?
      !confidential?
    end

    def display_name
      Copy.client_name(name)
    end

    def operations?
      RecordingStudioOauth::Integration.operations_client?(self)
    end

    def self_registered?
      self_registered == true
    end

    def registered_for_api?(request_api)
      request_key = request_api.to_s
      return true if public? && api_key == "public"

      api_key == request_key
    end

    def revoked?
      revoked_at.present?
    end

    def active?
      !revoked?
    end

    def redirect_uri_allowed?(uri)
      normalized = uri.to_s
      Array(redirect_uris).any? { |allowed| allowed.to_s == normalized }
    end

    def allows_return_to?(return_to)
      return false unless use_central_relay?

      ReturnUrlRules.allow?(
        return_to,
        patterns: allowed_return_patterns,
        exact_urls: exact_return_urls
      )
    end

    def authenticate_secret?(secret)
      return false if public?
      return false if client_secret_digest.blank? || secret.blank?

      TokenDigest.matches?(client_secret_digest, secret)
    end

    def session_token_secret
      SecretBox.decrypt(session_token_secret_ciphertext)
    end

    def session_token_secret=(plain)
      return if plain.nil?

      stripped = plain.to_s
      return if stripped.empty?

      self.session_token_secret_ciphertext = SecretBox.encrypt(stripped)
    end

    def session_token_verify_ready?
      session_token_provider.present? && session_token_audience.present? && session_token_secret.present?
    end

    def session_token_configured?
      session_token_provider.present? || session_token_audience.present? || session_token_secret_ciphertext.present?
    end

    def revoke!(time: Time.current)
      update!(revoked_at: time) if revoked_at.nil?
    end

    private

    def assign_client_id
      self.client_id = OauthClientSecret.generate_client_id if client_id.blank?
    end

    def assign_token_endpoint_auth_method
      return if token_endpoint_auth_method.present?

      self.token_endpoint_auth_method = confidential? ? "client_secret_basic" : "none"
    end

    def normalize_session_token_fields
      self.session_token_provider = session_token_provider.to_s.strip.downcase.presence
      self.session_token_audience = session_token_audience.to_s.strip.presence
    end

    def normalize_plugin_key_value
      self.plugin_key = self.class.normalize_plugin_key(plugin_key)
    end

    def redirect_uris_must_be_absolute
      return unless list_changed?(:redirect_uris)

      Array(redirect_uris).each do |uri|
        error = redirect_uri_rule_error(uri)
        next if error.nil?

        errors.add(:redirect_uris, error)
        break
      end
    end

    def redirect_uri_rule_error(uri)
      if self_registered?
        RedirectUriRules.self_registered_uri_error(uri)
      else
        RedirectUriRules.staff_registered_uri_error(
          uri,
          allowed_schemes: RecordingStudioOauth.configuration.allowed_custom_redirect_schemes
        )
      end
    end

    def return_lists_are_strings
      %i[allowed_return_patterns exact_return_urls].each do |attribute|
        list = public_send(attribute)
        next if list.is_a?(Array) && list.all? { |item| item.is_a?(String) }

        errors.add(attribute, "must be a list of text lines")
      end
    end

    def exact_return_urls_must_be_absolute
      each_absolute_http(:exact_return_urls, allow_userinfo: false)
    end

    def allowed_return_patterns_must_be_valid
      return unless list_changed?(:allowed_return_patterns)

      Array(allowed_return_patterns).each do |pattern|
        error = ReturnUrlRules.pattern_error(pattern)
        next if error.nil?

        errors.add(:allowed_return_patterns, error)
        break
      end
    end

    def list_changed?(attribute)
      return true unless persisted?

      Array(attribute_in_database(attribute)).map(&:to_s) != Array(public_send(attribute)).map(&:to_s)
    end

    def central_relay_has_a_return_rule
      return unless use_central_relay?
      return if Array(allowed_return_patterns).any? || Array(exact_return_urls).any?

      errors.add(:use_central_relay, "needs a return pattern or an exact URL")
    end

    def each_absolute_http(attribute, allow_userinfo:)
      Array(public_send(attribute)).each do |uri|
        next if absolute_http?(uri, allow_userinfo: allow_userinfo)

        errors.add(attribute, absolute_http_error(uri))
        break
      end
    end

    def absolute_http?(uri, allow_userinfo:)
      parsed = URI.parse(uri.to_s)
      parsed.is_a?(URI::HTTP) && parsed.host.present? && parsed.fragment.nil? && allowed_userinfo?(parsed, allow_userinfo)
    rescue URI::InvalidURIError
      false
    end

    def allowed_userinfo?(parsed, allow_userinfo)
      allow_userinfo || parsed.userinfo.nil?
    end

    def absolute_http_error(uri)
      URI.parse(uri.to_s)
      "must be absolute HTTP(S) URIs without fragments"
    rescue URI::InvalidURIError
      "must be valid URIs"
    end

    def confidential_clients_require_secret_digest
      return unless confidential?
      return if client_secret_digest.present?

      errors.add(:client_secret_digest, "is required for confidential clients")
    end

    def api_key_must_not_change
      errors.add(:api_key, "cannot be changed") if will_save_change_to_api_key?
    end
  end
end
