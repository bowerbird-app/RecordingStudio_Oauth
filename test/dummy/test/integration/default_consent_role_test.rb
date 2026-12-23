# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class DefaultConsentRoleTest < ActionDispatch::IntegrationTest
  include OauthDummyHelpers
  include Devise::Test::IntegrationHelpers

  setup do
    @previous_default_consent_role = RecordingStudioOauth.configuration.default_consent_role
    @pkce = pkce_pair
    @oauth_client, = create_oauth_client(name: "Consent Role App")
  end

  teardown do
    RecordingStudioOauth.configuration.default_consent_role = @previous_default_consent_role
    Current.actor = nil if defined?(Current)
  end

  test "unconfigured default stays view for an admin" do
    _admin, _root, access = sign_in_member(role: :admin)

    get authorize_path, params: authorize_params.merge(access_recording_id: access.id)

    assert_response :success
    assert_selected_role "view"
    assert_select "select[name='role'] option[value='view']"
    assert_select "select[name='role'] option[value='edit']"
    assert_select "select[name='role'] option[value='admin']"
  end

  test "default_consent_role edit starts admin and edit members at edit" do
    RecordingStudioOauth.configuration.default_consent_role = "edit"

    _admin, _admin_root, admin_access = sign_in_member(role: :admin, email: "consent-admin-edit@example.com")
    get authorize_path, params: authorize_params.merge(access_recording_id: admin_access.id)
    assert_response :success
    assert_selected_role "edit"
    assert_select "select[name='role'] option[value='admin']"
    assert_select "select[name='role'] option[value='view']"

    post authorize_path, params: authorize_params.merge(
      access_recording_id: admin_access.id,
      role: "edit",
      decision: "connect"
    )
    assert_response :redirect
    assert_equal "edit", latest_authorization_for("consent-admin-edit@example.com").role

    _editor, _edit_root, edit_access = sign_in_member(role: :edit, email: "consent-editor-edit@example.com")
    get authorize_path, params: authorize_params.merge(access_recording_id: edit_access.id)
    assert_response :success
    assert_selected_role "edit"
    assert_select "select[name='role'] option[value='admin']", count: 0
  end

  test "default_consent_role edit clamps a view member to view" do
    RecordingStudioOauth.configuration.default_consent_role = "edit"
    _viewer, _root, view_access = sign_in_member(role: :view, email: "consent-viewer-edit@example.com")

    get authorize_path, params: authorize_params.merge(access_recording_id: view_access.id)

    assert_response :success
    assert_select "select[name='role']", count: 0
    assert_select "input[name='role'][type=hidden][value=view]"
  end

  test "default_consent_role highest follows each member ceiling" do
    RecordingStudioOauth.configuration.default_consent_role = :highest

    _admin, _admin_root, admin_access = sign_in_member(role: :admin, email: "consent-admin-highest@example.com")
    get authorize_path, params: authorize_params.merge(access_recording_id: admin_access.id)
    assert_response :success
    assert_selected_role "admin"

    _editor, _edit_root, edit_access = sign_in_member(role: :edit, email: "consent-editor-highest@example.com")
    get authorize_path, params: authorize_params.merge(access_recording_id: edit_access.id)
    assert_response :success
    assert_selected_role "edit"

    _viewer, _view_root, view_access = sign_in_member(role: :view, email: "consent-viewer-highest@example.com")
    get authorize_path, params: authorize_params.merge(access_recording_id: view_access.id)
    assert_response :success
    assert_select "input[name='role'][type=hidden][value=view]"
  end

  test "unallowed role query falls back on get and is rejected on post" do
    RecordingStudioOauth.configuration.default_consent_role = "edit"
    _editor, _root, edit_access = sign_in_member(role: :edit, email: "consent-editor-query@example.com")

    get authorize_path, params: authorize_params.merge(
      access_recording_id: edit_access.id,
      role: "admin"
    )

    assert_response :success
    assert_selected_role "edit"
    assert_select "select[name='role'] option[selected][value='admin']", count: 0

    assert_no_difference -> { RecordingStudioOauth::OauthAuthorization.where(oauth_client: @oauth_client).count } do
      post authorize_path, params: authorize_params.merge(
        access_recording_id: edit_access.id,
        role: "admin",
        decision: "connect"
      )
    end

    assert_response :unprocessable_entity
  end

  test "allowed role query still preselects that eligible role" do
    _admin, _root, admin_access = sign_in_member(role: :admin, email: "consent-admin-query@example.com")

    get authorize_path, params: authorize_params.merge(
      access_recording_id: admin_access.id,
      role: "edit"
    )

    assert_response :success
    assert_selected_role "edit"
  end

  private

  def sign_in_member(role:, email: "consent-#{role}-#{SecureRandom.hex(3)}@example.com")
    user = create_user(email: email)
    root_recording, access_recording = create_access_recording_for(
      user: user,
      workspace_name: "Consent #{role} #{SecureRandom.hex(3)}",
      role: role
    )
    sign_in user
    [user, root_recording, access_recording]
  end

  def latest_authorization_for(email)
    user = User.find_by!(email: email)
    RecordingStudioOauth::OauthAuthorization.find_by!(oauth_client: @oauth_client, manager_actor: user)
  end

  def assert_selected_role(role)
    assert_select "select[name='role'] option[selected][value=?]", role
  end

  def authorize_params
    {
      response_type: "code",
      client_id: @oauth_client.client_id,
      redirect_uri: "http://127.0.0.1/callback",
      state: "xyz",
      code_challenge: @pkce.fetch(:challenge),
      code_challenge_method: "S256"
    }
  end
end
