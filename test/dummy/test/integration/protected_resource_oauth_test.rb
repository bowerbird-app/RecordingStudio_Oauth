# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class ProtectedResourceOauthTest < ActionDispatch::IntegrationTest
  include OauthDummyHelpers
  include Devise::Test::IntegrationHelpers

  HOST = "http://www.example.com"
  API_RESOURCE = "#{HOST}/recording_studio_api/api"
  MCP_RESOURCE = "#{HOST}/recording_studio_mcp"
  OPERATIONS_API_RESOURCE = "#{HOST}/recording_studio_api/apis/operations"
  OPERATIONS_MCP_RESOURCE = "#{HOST}/recording_studio_mcp/apis/operations"

  setup do
    @user = create_user
    @root_recording, @access_recording = create_access_recording_for(user: @user)
    @pkce = pkce_pair
    @oauth_client, = create_oauth_client
    sign_in @user
  end

  teardown do
    Current.actor = nil if defined?(Current)
    RecordingStudioOauth.configuration.public_origin = nil
  end

  test "authorize rejects an unknown resource with invalid_target" do
    get authorize_path, params: authorize_params.merge(resource: "#{HOST}/unknown")

    assert_response :bad_request
    assert_includes response.body, "resource is not a registered protected resource"
  end

  test "authorize accepts MCP and API resources" do
    get authorize_path, params: authorize_params.merge(resource: MCP_RESOURCE)

    assert_response :success
    assert_includes response.body, @oauth_client.name

    get authorize_path, params: authorize_params.merge(resource: API_RESOURCE)

    assert_response :success
    assert_includes response.body, @oauth_client.name
  end

  test "authorize without resource still works" do
    get authorize_path, params: authorize_params

    assert_response :success
    assert_includes response.body, @oauth_client.name
  end

  test "token rejects an unknown resource with invalid_target" do
    approved = approve_delegated_oauth(
      oauth_client: @oauth_client,
      user: @user,
      access_recording: @access_recording,
      pkce: @pkce
    )

    post api_token_path, params: token_params(code: approved.fetch(:code), resource: "#{HOST}/unknown")

    assert_response :bad_request
    assert_equal "invalid_target", JSON.parse(response.body).fetch("error")
    assert_equal 0, RecordingStudioOauth::OauthAccessToken.where(oauth_authorization: approved.fetch(:authorization)).count
  end

  test "token accepts MCP and API resources and omits still work" do
    mcp = approve_delegated_oauth(
      oauth_client: @oauth_client,
      user: @user,
      access_recording: @access_recording,
      pkce: @pkce
    )
    post api_token_path, params: token_params(code: mcp.fetch(:code), resource: MCP_RESOURCE)

    assert_response :success
    mcp_body = JSON.parse(response.body)
    mcp_token = mcp_body.fetch("access_token")
    assert_match(/\Arsoauth_at_/, mcp_token)
    assert_equal MCP_RESOURCE, mcp_body.fetch("resource")
    assert_equal "", mcp_body.fetch("scope")

    get "/recording_studio_api/api/v1/workspaces",
        headers: {
          "Authorization" => "Bearer #{mcp_token}",
          "Accept" => "application/json"
        }
    assert_response :success

    api_pkce = pkce_pair
    api = approve_delegated_oauth(
      oauth_client: @oauth_client,
      user: @user,
      access_recording: @access_recording,
      pkce: api_pkce
    )
    post api_token_path, params: token_params(
      code: api.fetch(:code),
      resource: API_RESOURCE,
      code_verifier: api_pkce.fetch(:verifier)
    )

    assert_response :success
    api_body = JSON.parse(response.body)
    assert_match(/\Arsoauth_at_/, api_body.fetch("access_token"))
    assert_equal API_RESOURCE, api_body.fetch("resource")
    assert_equal "", api_body.fetch("scope")

    omitted_pkce = pkce_pair
    omitted = approve_delegated_oauth(
      oauth_client: @oauth_client,
      user: @user,
      access_recording: @access_recording,
      pkce: omitted_pkce
    )
    post api_token_path, params: token_params(
      code: omitted.fetch(:code),
      code_verifier: omitted_pkce.fetch(:verifier)
    )

    assert_response :success
    omitted_body = JSON.parse(response.body)
    assert_match(/\Arsoauth_at_/, omitted_body.fetch("access_token"))
    refute omitted_body.key?("resource")
    assert_equal "", omitted_body.fetch("scope")
  end

  test "operations authorize and token accept the named MCP resource" do
    ops_client, = create_oauth_client(name: "Ops MCP App", api: "operations")

    get named_authorize_path("operations"), params: authorize_params.merge(
      client_id: ops_client.client_id,
      resource: OPERATIONS_MCP_RESOURCE
    )

    assert_response :success
    assert_includes response.body, ops_client.name
    refute_includes response.body, "resource is not a registered protected resource"

    get named_authorize_path("operations"), params: authorize_params.merge(
      client_id: ops_client.client_id,
      resource: OPERATIONS_API_RESOURCE
    )

    assert_response :success
    assert_includes response.body, ops_client.name

    get named_authorize_path("operations"), params: authorize_params.merge(
      client_id: ops_client.client_id,
      resource: MCP_RESOURCE
    )

    assert_response :bad_request
    assert_includes response.body, "resource is not a registered protected resource"

    ops_pkce = pkce_pair
    approved = approve_delegated_oauth(
      oauth_client: ops_client,
      user: @user,
      access_recording: @access_recording,
      pkce: ops_pkce
    )
    post named_api_token_path("operations"), params: token_params(
      code: approved.fetch(:code),
      resource: OPERATIONS_MCP_RESOURCE,
      code_verifier: ops_pkce.fetch(:verifier)
    ).merge(client_id: ops_client.client_id)

    assert_response :success
    ops_body = JSON.parse(response.body)
    assert_match(/\Arsoauth_at_/, ops_body.fetch("access_token"))
    assert_equal OPERATIONS_MCP_RESOURCE, ops_body.fetch("resource")
    assert_equal "", ops_body.fetch("scope")
  end

  test "token response keeps existing fields and only adds scope and resource" do
    approved = approve_delegated_oauth(
      oauth_client: @oauth_client,
      user: @user,
      access_recording: @access_recording,
      pkce: @pkce
    )
    post api_token_path, params: token_params(code: approved.fetch(:code), resource: MCP_RESOURCE)

    assert_response :success
    issued = JSON.parse(response.body)
    assert_existing_token_response_fields(issued, authorization: approved.fetch(:authorization))
    assert_equal MCP_RESOURCE, issued.fetch("resource")
    assert_equal "", issued.fetch("scope")

    post api_token_path, params: {
      grant_type: "refresh_token",
      client_id: @oauth_client.client_id,
      refresh_token: issued.fetch("refresh_token"),
      resource: MCP_RESOURCE
    }

    assert_response :success
    rotated = JSON.parse(response.body)
    assert_existing_token_response_fields(rotated, authorization: approved.fetch(:authorization))
    assert_equal MCP_RESOURCE, rotated.fetch("resource")
    assert_equal "", rotated.fetch("scope")
    refute_equal issued.fetch("access_token"), rotated.fetch("access_token")
    refute_equal issued.fetch("refresh_token"), rotated.fetch("refresh_token")
  end

  test "token rejects repeated resource params" do
    approved = approve_delegated_oauth(
      oauth_client: @oauth_client,
      user: @user,
      access_recording: @access_recording,
      pkce: @pkce
    )

    post api_token_path, params: token_params(code: approved.fetch(:code)).merge(
      resource: [MCP_RESOURCE, API_RESOURCE]
    )

    assert_response :bad_request
    assert_equal "invalid_target", JSON.parse(response.body).fetch("error")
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

  EXISTING_TOKEN_RESPONSE_KEYS = %w[
    access_token
    token_type
    expires_in
    refresh_token
    created_at
    oauth_authorization_id
  ].freeze
  ADDITIVE_TOKEN_RESPONSE_KEYS = %w[scope resource].freeze

  def assert_existing_token_response_fields(body, authorization:)
    EXISTING_TOKEN_RESPONSE_KEYS.each do |key|
      assert body.key?(key), "expected #{key} to stay in the token response"
    end
    extra = body.keys - EXISTING_TOKEN_RESPONSE_KEYS
    unexpected = extra - ADDITIVE_TOKEN_RESPONSE_KEYS
    assert_empty unexpected
    assert_equal "Bearer", body.fetch("token_type")
    assert_kind_of Integer, body.fetch("expires_in")
    assert_operator body.fetch("expires_in"), :>, 0
    assert_kind_of Integer, body.fetch("created_at")
    assert_equal authorization.id, body.fetch("oauth_authorization_id")
    assert_match RecordingStudioOauth::AccessToken::TOKEN_PATTERN, body.fetch("access_token")
    assert_match RecordingStudioOauth::RefreshToken::TOKEN_PATTERN, body.fetch("refresh_token")
  end

  def token_params(code:, resource: nil, code_verifier: nil)
    {
      grant_type: "authorization_code",
      client_id: @oauth_client.client_id,
      code: code,
      redirect_uri: "http://127.0.0.1/callback",
      code_verifier: code_verifier || @pkce.fetch(:verifier),
      resource: resource
    }.compact
  end
end
