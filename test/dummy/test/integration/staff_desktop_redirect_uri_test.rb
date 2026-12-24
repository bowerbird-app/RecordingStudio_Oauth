# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class StaffDesktopRedirectUriTest < ActionDispatch::IntegrationTest
  include OauthDummyHelpers
  include Devise::Test::IntegrationHelpers

  GROKBOT = "grokbot://mcp/oauth/callback"
  CURSOR = "cursor://anysphere.cursor-mcp/oauth/callback"

  setup do
    @previous_schemes = RecordingStudioOauth.configuration.allowed_custom_redirect_schemes.dup
    @user = create_user
    @root_recording, @access_recording = create_access_recording_for(user: @user)
    @pkce = pkce_pair
    sign_in @user
  end

  teardown do
    RecordingStudioOauth.configuration.allowed_custom_redirect_schemes = @previous_schemes
    Current.actor = nil if defined?(Current)
  end

  test "staff grokbot callback authorize approve and deny redirect to the exact URI" do
    RecordingStudioOauth.configuration.allowed_custom_redirect_schemes = %w[grokbot cursor]
    assert_desktop_authorize_approve_and_deny GROKBOT
  end

  test "staff cursor callback authorize approve and deny redirect to the exact URI" do
    RecordingStudioOauth.configuration.allowed_custom_redirect_schemes = %w[grokbot cursor]
    assert_desktop_authorize_approve_and_deny CURSOR
  end

  test "staff cannot save a grokbot callback when custom schemes are not configured" do
    RecordingStudioOauth.configuration.allowed_custom_redirect_schemes = []

    assert_raises(ActiveRecord::RecordInvalid) do
      create_oauth_client(name: "Blocked Desktop", redirect_uris: [GROKBOT])
    end
  end

  test "self-registered DCR cannot register a grokbot callback even when staff schemes are configured" do
    RecordingStudioOauth.configuration.allowed_custom_redirect_schemes = %w[grokbot cursor]
    previous = RecordingStudioOauth.configuration.allow_self_registered_apps?
    RecordingStudioOauth.configuration.allow_self_registered_apps = true

    post "/recording_studio_oauth/register",
         params: {
           client_name: "Desktop DCR",
           redirect_uris: [GROKBOT],
           token_endpoint_auth_method: "none"
         },
         as: :json

    assert_response :bad_request
    assert_equal "invalid_redirect_uri", JSON.parse(response.body).fetch("error")
  ensure
    RecordingStudioOauth.configuration.allow_self_registered_apps = previous
  end

  private

  def assert_desktop_authorize_approve_and_deny(callback)
    oauth_client, = create_oauth_client(name: "Desktop #{callback}", redirect_uris: [callback])
    params = authorize_params(oauth_client, callback)

    get authorize_path, params: params.except(:code_challenge, :code_challenge_method)
    assert_redirects_to_callback callback
    query = redirect_query
    assert_equal "invalid_request", query.fetch("error")
    assert_equal "xyz", query.fetch("state")

    post authorize_path, params: params.merge(
      access_recording_id: @access_recording.id,
      role: "view",
      decision: "connect"
    )
    assert_redirects_to_callback callback
    code = redirect_query.fetch("code")
    assert_match(/\Arsoauth_ac_/, code)
    assert_equal "xyz", redirect_query.fetch("state")

    post authorize_path, params: params.merge(
      access_recording_id: @access_recording.id,
      role: "view",
      decision: "cancel"
    )
    assert_redirects_to_callback callback
    denied = redirect_query
    assert_equal "access_denied", denied.fetch("error")
    assert_equal "xyz", denied.fetch("state")
  end

  def authorize_params(oauth_client, callback)
    {
      response_type: "code",
      client_id: oauth_client.client_id,
      redirect_uri: callback,
      state: "xyz",
      code_challenge: @pkce.fetch(:challenge),
      code_challenge_method: "S256"
    }
  end

  def assert_redirects_to_callback(callback)
    assert_equal 302, response.status
    location = response.headers["Location"]
    assert location.start_with?("#{callback}?"), "expected Location #{callback}?…, got #{location.inspect}"
  end

  def redirect_query
    URI.decode_www_form(URI.parse(response.headers["Location"]).query.to_s).to_h
  end
end
