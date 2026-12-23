# frozen_string_literal: true

module RecordingStudioOauth
  module DefaultConsentRole
    HIGHEST = "highest"

    module_function

    def normalize(value)
      normalized = value.to_s
      names = role_names
      allowed = [HIGHEST, *names]
      raise ArgumentError, "default_consent_role must be \"highest\" or one of #{names.join(', ')}" unless allowed.include?(normalized)

      normalized
    end

    def role_names
      names = oauth_authorization_role_names
      return names if names.present?

      if defined?(RecordingStudio::Access) && RecordingStudio::Access.respond_to?(:roles)
        RecordingStudio::Access.roles.keys.map(&:to_s)
      elsif defined?(RecordingStudio::AccessRoles::ORDER)
        RecordingStudio::AccessRoles::ORDER.keys.map(&:to_s)
      else
        %w[view edit admin]
      end
    end

    def oauth_authorization_role_names
      RecordingStudioOauth::OauthAuthorization.role_names
    rescue NameError
      nil
    end
  end
end
