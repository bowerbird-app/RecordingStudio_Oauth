# frozen_string_literal: true

require "uri"

module RecordingStudioOauth
  module RedirectUriRules
    LOOPBACK_HOSTS = %w[localhost 127.0.0.1 ::1].freeze
    MAX_LENGTH = 2048
    HTTPS_OR_LOOPBACK = "redirect URIs must be https, or http on localhost, 127.0.0.1, or [::1]"

    module_function

    def self_registered_error(uris)
      list = Array(uris)
      return "redirect_uris is required" if list.empty?

      list.each do |uri|
        error = self_registered_uri_error(uri)
        return error if error
      end

      nil
    end

    def self_registered_uri_error(uri)
      text_error = uri_text_error(uri)
      return text_error if text_error

      parsed = parse_http(uri.to_s)
      parsed ? parsed_uri_error(parsed) : "redirect URIs must be valid URIs"
    end

    def staff_registered_uri_error(uri, allowed_schemes: RecordingStudioOauth.configuration.allowed_custom_redirect_schemes)
      text_error = uri_text_error(uri)
      return text_error if text_error

      parsed = parse_uri(uri.to_s)
      parsed ? staff_parsed_uri_error(parsed, allowed_schemes) : "redirect URIs must be valid URIs"
    end

    def parsed_uri_error(parsed)
      shape = parsed_shape_error(parsed)
      return shape if shape
      return HTTPS_OR_LOOPBACK unless https_or_loopback?(parsed)

      nil
    end

    def staff_parsed_uri_error(parsed, allowed_schemes)
      shape = parsed_shape_error(parsed)
      return shape if shape
      return staff_scheme_error(allowed_schemes) unless staff_scheme_allowed?(parsed, allowed_schemes)

      nil
    end

    def parsed_shape_error(parsed)
      return "redirect URIs must not include a fragment" if parsed.fragment.present?
      return "redirect URIs must not include user info" if parsed.userinfo.present?
      return "redirect URIs must have a host" if parsed.host.blank?
      return "redirect URIs must not use a wildcard host" if wildcard_host?(parsed.host)

      nil
    end

    def uri_text_error(uri)
      return "redirect URIs must be text" unless uri.is_a?(String)

      raw = uri.to_s
      return "redirect URIs must not be blank" if raw.strip.empty?
      return "redirect URIs must be #{MAX_LENGTH} characters or fewer" if raw.bytesize > MAX_LENGTH

      nil
    end

    def https_or_loopback?(parsed)
      parsed.is_a?(URI::HTTPS) || (parsed.is_a?(URI::HTTP) && loopback_host?(parsed.host))
    end

    def staff_scheme_allowed?(parsed, allowed_schemes)
      https_or_loopback?(parsed) || Array(allowed_schemes).include?(parsed.scheme.to_s.downcase)
    end

    def staff_scheme_error(allowed_schemes)
      extras = Array(allowed_schemes)
      return HTTPS_OR_LOOPBACK if extras.empty?

      "#{HTTPS_OR_LOOPBACK}, or #{extras.map { |scheme| "#{scheme}://" }.join(' or ')}"
    end

    def parse_http(raw)
      parsed = parse_uri(raw)
      parsed if parsed.is_a?(URI::HTTP)
    end

    def parse_uri(raw)
      URI.parse(raw)
    rescue URI::InvalidURIError
      nil
    end

    def wildcard_host?(host)
      host.to_s.include?("*")
    end

    def loopback_host?(host)
      LOOPBACK_HOSTS.include?(host.to_s.downcase.delete_prefix("[").delete_suffix("]"))
    end
  end
end
