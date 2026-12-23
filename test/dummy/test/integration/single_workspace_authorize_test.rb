# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class SingleWorkspaceAuthorizeTest < ActionDispatch::IntegrationTest
  include OauthDummyHelpers
  include Devise::Test::IntegrationHelpers

  setup do
    @user = create_user
    @root_recording, @access_recording = create_access_recording_for(
      user: @user,
      workspace_name: "Solo Workspace"
    )
    @pkce = pkce_pair
    @oauth_client, = create_oauth_client(name: "Solo Connect App")
    sign_in @user
  end

  teardown do
    Current.actor = nil if defined?(Current)
  end

  test "one eligible workspace skips the picker and lands on consent" do
    get authorize_path, params: authorize_params

    assert_response :success
    assert_includes response.body, "Solo Workspace permissions"
    refute_includes response.body, "wants to connect"
    assert_select "input[name='access_recording_id'][value=?]", @access_recording.id
    assert_select "button[name='decision'][value='connect']"
    assert_select "button[name='decision'][value='cancel']"
    assert_select "[role='listitem'] a[href*='access_recording_id']", count: 0
  end

  test "allowing the auto-selected workspace issues a code and token pair" do
    get authorize_path, params: authorize_params
    assert_response :success
    assert_select "input[name='access_recording_id'][value=?]", @access_recording.id

    post authorize_path, params: authorize_params.merge(
      access_recording_id: @access_recording.id,
      role: "view",
      decision: "connect"
    )

    assert_response :redirect
    code = URI.decode_www_form(URI.parse(response.redirect_url).query.to_s).to_h.fetch("code")
    assert_match(/\Arsoauth_ac_/, code)

    post api_token_path, params: {
      grant_type: "authorization_code",
      client_id: @oauth_client.client_id,
      code: code,
      redirect_uri: "http://127.0.0.1/callback",
      code_verifier: @pkce.fetch(:verifier)
    }

    assert_response :success
    issued = JSON.parse(response.body)
    assert_match(/\Arsoauth_at_/, issued.fetch("access_token"))
    assert_match(/\Arsoauth_rt_/, issued.fetch("refresh_token"))
  end

  test "two eligible workspaces still show the picker" do
    second_root, second_access = create_access_recording_for(
      user: @user,
      workspace_name: "Second Workspace"
    )

    get authorize_path, params: authorize_params

    assert_response :success
    assert_includes response.body, "#{@oauth_client.name} wants to connect"
    refute_includes response.body, "permissions"
    labels = css_select("[role='listitem'] .min-w-0.flex-1").map { |node| node.text.strip }
    assert_includes labels, @root_recording.recordable.name
    assert_includes labels, second_root.recordable.name
    assert_includes response.body, "access_recording_id=#{@access_recording.id}"
    assert_includes response.body, "access_recording_id=#{second_access.id}"
    assert_select "button[name='decision'][value='connect']", count: 0
  end

  test "zero eligible workspaces still show the empty state" do
    empty_user = create_user(email: "no-workspace-oauth@example.com")
    sign_in empty_user

    get authorize_path, params: authorize_params

    assert_response :success
    assert_includes response.body, "No place to connect from yet"
    assert_includes response.body, "Ask someone to invite you, then try again."
    refute_includes response.body, "permissions"
    assert_select "button[name='decision'][value='connect']", count: 0
  end

  test "an invalid access recording id does not fall back to the only workspace" do
    get authorize_path, params: authorize_params.merge(access_recording_id: "missing-access")

    assert_response :success
    assert_includes response.body, "That access is gone. Connect again."
    refute_includes response.body, "Solo Workspace permissions"
    assert_select "button[name='decision'][value='connect']", count: 0
    assert_select "input[name='access_recording_id'][value=?]", @access_recording.id, count: 0
  end

  test "an unauthorized access recording id does not fall back to the only workspace" do
    other_user = create_user(email: "other-workspace-oauth@example.com")
    _other_root, other_access = create_access_recording_for(
      user: other_user,
      workspace_name: "Someone Else"
    )

    get authorize_path, params: authorize_params.merge(access_recording_id: other_access.id)

    assert_response :success
    assert_includes response.body, "That access is gone. Connect again."
    refute_includes response.body, "Solo Workspace permissions"
    refute_includes response.body, "Someone Else"
    assert_select "button[name='decision'][value='connect']", count: 0
  end

  test "an explicit eligible access recording id still opens consent" do
    get authorize_path, params: authorize_params.merge(access_recording_id: @access_recording.id)

    assert_response :success
    assert_includes response.body, "Solo Workspace permissions"
    assert_select "input[name='access_recording_id'][value=?]", @access_recording.id
    assert_select "button[name='decision'][value='connect']"
  end

  private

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
