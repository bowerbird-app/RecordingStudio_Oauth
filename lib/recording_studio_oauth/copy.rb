# frozen_string_literal: true

require "i18n"

module RecordingStudioOauth
  module Copy
    PREFIX = "recording_studio.oauth"
    UNSET = Object.new.freeze

    module_function

    def t(key, **)
      I18n.t("#{PREFIX}.#{key}", **)
    end

    def l(object, **)
      I18n.l(object, **)
    end

    def provided?(value)
      !value.equal?(UNSET)
    end

    def value(override, key, **)
      provided?(override) ? override : t(key, **)
    end

    # Host config that still matches the English default follows the locale.
    # A different string (including blank after presence) is host copy and wins.
    def defaulted(value, default, key, **)
      return t(key, **) if value.nil? || value == default

      value
    end

    def role_name(role)
      name = role.to_s
      t("roles.#{name}", default: name.humanize)
    end

    def scope_description(name, fallback)
      t("scopes.#{name}", default: fallback)
    end

    # Blank names and the stored self-registered default translate here.
    # Any other name is data and stays as stored.
    def client_name(name)
      stored = name.to_s.strip
      return t("clients.connected_app") if stored.empty?
      return t("clients.self_registered_app") if stored == Services::RegisterOauthClient::DEFAULT_NAME

      stored
    end

    def error_page_description(error)
      copy = error[:copy] || error["copy"]
      return t("errors.#{copy}") if copy.present?

      error[:error_description].to_s.presence || t("errors.invalid_request")
    end
  end
end
