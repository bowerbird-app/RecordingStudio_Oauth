# frozen_string_literal: true

module RecordingStudioOauth
  module Concerns
    module ConnectRoles
      extend ActiveSupport::Concern

      included do
        helper_method :show_permission_choice?, :default_consent_role, :consent_role_value
      end

      private

      def show_permission_choice?
        Array(@role_options).many?
      end

      def default_consent_role
        eligible = eligible_consent_roles
        return "view" if eligible.empty?

        configured = RecordingStudioOauth.configuration.default_consent_role.to_s
        return highest_consent_role(eligible) || "view" if configured == "highest"
        return configured if eligible.include?(configured)

        clamped = eligible.select { |role| OauthAuthorization.role_at_or_below?(role, configured) }
        highest_consent_role(clamped) || "view"
      end

      def consent_role_value
        requested = params[:role].to_s.presence
        return requested if requested.present? && eligible_consent_roles.include?(requested)

        default_consent_role
      end

      def eligible_consent_roles
        Array(@role_options).map { |(_label, value)| value.to_s }
      end

      def highest_consent_role(roles)
        ranked = Array(roles).select { |role| OauthAuthorization.role_rank(role) }
        ranked.max_by { |role| OauthAuthorization.role_rank(role) }
      end

      def role_options_for(access_recording)
        current_role = manager_access_role(access_recording)
        return [] if current_role.blank?

        OauthAuthorization.role_names.filter_map do |role|
          next unless OauthAuthorization.role_at_or_below?(role, current_role)

          [Copy.role_name(role), role]
        end
      end

      def role_allowed_for?(access_recording, role)
        OauthAuthorization.role_at_or_below?(role, manager_access_role(access_recording))
      end

      def manager_access_role(access_recording)
        recordable = access_recording&.recordable
        return unless recordable.is_a?(RecordingStudio::Access)

        recordable.role
      end
    end
  end
end
