# frozen_string_literal: true

module RecordingStudioOauth
  module Concerns
    module ConnectAuthorizeErrors
      extend ActiveSupport::Concern

      RECONNECT_CODES = %i[access_gone role_changed].freeze

      private

      def render_selection_error
        @errors << access_selection_error
        render :index, status: :unprocessable_entity
      end

      def render_role_error
        @errors << Services::CreateOauthAuthorization.role_changed_message
        render :index, status: :unprocessable_entity
      end

      def access_selection_error
        return reconnect_missing_access_message if requested_access_recording_id.present?
        return Copy.t("errors.invite_first") if @access_candidates.empty?

        Copy.t("errors.pick_place")
      end

      def reconnect_missing_access_message
        Services::CreateOauthAuthorization.access_gone_message
      end

      def reconnect_error?(result)
        return true if reconnect_code?(result)

        message = result.respond_to?(:error) ? result.error.to_s : result.to_s
        message.include?("exceed")
      end

      def reconnect_code?(result)
        return false unless result.respond_to?(:errors)

        Array(result.errors).map { |code| code.to_s.to_sym }.intersect?(RECONNECT_CODES)
      end

      def render_oauth_error(code, description, copy: nil)
        @oauth_error = { error: code, error_description: description, copy: copy }.compact
        render :error, status: OauthErrorMapper.status_for(@oauth_error)
      end
    end
  end
end
