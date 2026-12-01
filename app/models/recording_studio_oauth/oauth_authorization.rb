# frozen_string_literal: true

module RecordingStudioOauth
  class OauthAuthorization < ApplicationRecord
    self.table_name = "recording_studio_oauth_authorizations"

    belongs_to :oauth_client, class_name: "RecordingStudioOauth::OauthClient", inverse_of: :authorizations
    belongs_to :manager_actor, polymorphic: true
    belongs_to :manager_access_recording,
               class_name: "RecordingStudio::Recording",
               inverse_of: false
    belongs_to :access_recording,
               class_name: "RecordingStudio::Recording",
               inverse_of: false,
               optional: true

    has_many :authorization_codes,
             class_name: "RecordingStudioOauth::OauthAuthorizationCode",
             dependent: :destroy,
             inverse_of: :oauth_authorization
    has_many :refresh_tokens,
             class_name: "RecordingStudioOauth::OauthRefreshToken",
             dependent: :destroy,
             inverse_of: :oauth_authorization
    has_many :access_tokens,
             class_name: "RecordingStudioOauth::OauthAccessToken",
             dependent: :destroy,
             inverse_of: :oauth_authorization

    validates :role, presence: true, inclusion: { in: ->(_) { role_names } }

    scope :active, -> { where(revoked_at: nil) }

    def name
      client = oauth_client
      return Copy.t("clients.connected_app") if client.nil?

      client.display_name
    end

    def revoked?
      revoked_at.present?
    end

    def active?
      !revoked? && granted_access_recording_active? && accessible_authorized?
    end

    def granted_access_recording_active?
      access_recording.present? && access_recording.recording_studio_trashable_kept?
    end

    def workspace_recording
      parent_or_root(access_recording) || parent_or_root(manager_access_recording)
    end

    def accessible_authorized?
      workspace = workspace_recording
      return false if workspace.blank? || workspace.recording_studio_trashable_trashed?

      RecordingStudioAccessible.authorized?(
        actor: self,
        recording: workspace,
        role: role
      )
    end

    def self.role_names
      access_role_ranks.keys.map(&:to_s)
    end

    def self.role_rank(role)
      ranks = access_role_ranks
      ranks[role.to_s] || ranks[role.to_s.to_sym]
    end

    def self.role_at_or_below?(requested, current)
      requested_rank = role_rank(requested)
      current_rank = role_rank(current)
      requested_rank.present? && current_rank.present? && requested_rank <= current_rank
    end

    def self.access_role_ranks
      if defined?(RecordingStudio::Access) && RecordingStudio::Access.respond_to?(:roles)
        RecordingStudio::Access.roles
      else
        RecordingStudio::AccessRoles::ORDER
      end
    end

    private

    def parent_or_root(recording)
      recording&.parent_recording || recording&.root_recording
    end
  end
end
