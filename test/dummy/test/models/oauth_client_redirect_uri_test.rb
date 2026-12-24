# frozen_string_literal: true

require "test_helper"

class OauthClientRedirectUriTest < ActiveSupport::TestCase
  include OauthDummyHelpers

  GROKBOT = "grokbot://mcp/oauth/callback"
  CURSOR = "cursor://anysphere.cursor-mcp/oauth/callback"

  setup do
    @previous_schemes = RecordingStudioOauth.configuration.allowed_custom_redirect_schemes.dup
  end

  teardown do
    RecordingStudioOauth.configuration.allowed_custom_redirect_schemes = @previous_schemes
  end

  test "staff-registered clients reject custom schemes when none are configured" do
    RecordingStudioOauth.configuration.allowed_custom_redirect_schemes = []

    assert_raises(ActiveRecord::RecordInvalid) do
      create_oauth_client(name: "Blocked Desktop", redirect_uris: [GROKBOT])
    end

    client, = create_oauth_client
    client.redirect_uris = [GROKBOT]
    refute client.valid?
    assert client.errors[:redirect_uris].any?
  end

  test "staff-registered clients accept grokbot and cursor callbacks when configured" do
    RecordingStudioOauth.configuration.allowed_custom_redirect_schemes = %w[grokbot cursor]

    grokbot, = create_oauth_client(name: "Grokbot App", redirect_uris: [GROKBOT])
    cursor, = create_oauth_client(name: "Cursor App", redirect_uris: [CURSOR])
    mixed, = create_oauth_client(
      name: "Desktop App",
      redirect_uris: [GROKBOT, CURSOR, "https://app.example.com/callback"]
    )

    refute grokbot.self_registered?
    assert grokbot.redirect_uri_allowed?(GROKBOT)
    assert cursor.redirect_uri_allowed?(CURSOR)
    assert mixed.redirect_uri_allowed?(GROKBOT)
    assert mixed.redirect_uri_allowed?(CURSOR)
    refute mixed.redirect_uri_allowed?("GROKBOT://mcp/oauth/callback")
  end

  test "staff-registered clients accept case-insensitive desktop schemes when configured" do
    RecordingStudioOauth.configuration.allowed_custom_redirect_schemes = %w[grokbot cursor]

    client, = create_oauth_client(
      name: "Cased Scheme",
      redirect_uris: ["GROKBOT://mcp/oauth/callback", "Cursor://anysphere.cursor-mcp/oauth/callback"]
    )

    assert client.redirect_uri_allowed?("GROKBOT://mcp/oauth/callback")
    assert client.redirect_uri_allowed?("Cursor://anysphere.cursor-mcp/oauth/callback")
    refute client.redirect_uri_allowed?(GROKBOT)
  end

  test "staff-registered clients reject other schemes opaque fragments userinfo and wildcards" do
    RecordingStudioOauth.configuration.allowed_custom_redirect_schemes = %w[grokbot cursor]

    client, = create_oauth_client
    [
      "javascript://example.com/x",
      "data://example.com/plain",
      "file://localhost/tmp",
      "vbscript://example.com/x",
      "myapp://host/callback",
      "grokbot:callback",
      "#{GROKBOT}#frag",
      "grokbot://user:pass@mcp/oauth/callback",
      "grokbot://*.mcp/oauth/callback",
      "http://example.com/callback"
    ].each do |uri|
      client.redirect_uris = [uri]
      refute client.valid?, "staff should reject #{uri}"
      assert client.errors[:redirect_uris].any?, uri
    end
  end

  test "self-registered clients still reject desktop schemes when staff allows them" do
    RecordingStudioOauth.configuration.allowed_custom_redirect_schemes = %w[grokbot cursor]

    client, = create_oauth_client(redirect_uris: ["https://app.example.com/callback"])
    client.update_columns(self_registered: true)
    client.reload

    [GROKBOT, CURSOR, "GROKBOT://mcp/oauth/callback"].each do |uri|
      client.redirect_uris = [uri]
      refute client.valid?, "self-registered should reject #{uri}"
      assert client.errors[:redirect_uris].any?
    end

    client.redirect_uris = ["https://app.example.com/ok"]
    assert client.valid?
  end
end
