# frozen_string_literal: true

require "test_helper"

class RedirectUriRulesTest < Minitest::Test
  GROKBOT = "grokbot://mcp/oauth/callback"
  CURSOR = "cursor://anysphere.cursor-mcp/oauth/callback"
  DESKTOP_SCHEMES = %w[grokbot cursor].freeze

  def test_requires_redirect_uris
    assert_equal "redirect_uris is required", RecordingStudioOauth::RedirectUriRules.self_registered_error([])
    assert_equal "redirect_uris is required", RecordingStudioOauth::RedirectUriRules.self_registered_error(nil)
  end

  def test_accepts_https_and_loopback_http
    assert_nil RecordingStudioOauth::RedirectUriRules.self_registered_error(["https://app.example.com/callback"])
    assert_nil RecordingStudioOauth::RedirectUriRules.self_registered_error(["http://localhost:6274/callback"])
    assert_nil RecordingStudioOauth::RedirectUriRules.self_registered_error(["http://127.0.0.1:6274/callback"])
    assert_nil RecordingStudioOauth::RedirectUriRules.self_registered_error(["http://[::1]:6274/callback"])
  end

  def test_rejects_http_non_loopback_fragments_wildcards_and_userinfo
    assert_match(/https/, RecordingStudioOauth::RedirectUriRules.self_registered_error(["http://example.com/callback"]))
    assert_match(/fragment/, RecordingStudioOauth::RedirectUriRules.self_registered_error(["https://example.com/callback#oops"]))
    assert_match(/wildcard/, RecordingStudioOauth::RedirectUriRules.self_registered_error(["https://*.example.com/callback"]))
    assert_match(/user info/, RecordingStudioOauth::RedirectUriRules.self_registered_error(["https://user:pass@example.com/callback"]))
    assert_match(/valid URIs/, RecordingStudioOauth::RedirectUriRules.self_registered_error(["not a uri"]))
  end

  def test_self_registered_rejects_custom_schemes_even_when_staff_allows_them
    [GROKBOT, CURSOR, "GROKBOT://mcp/oauth/callback", "javascript:alert(1)", "data:text/plain,hi",
     "file:///tmp", "vbscript:msgbox(1)", "myapp://callback"].each do |uri|
      error = RecordingStudioOauth::RedirectUriRules.self_registered_uri_error(uri)
      refute_nil error, "self-registered should reject #{uri}"
    end
  end

  def test_staff_registered_with_default_schemes_rejects_custom_callbacks
    [GROKBOT, CURSOR, "GROKBOT://mcp/oauth/callback"].each do |uri|
      error = RecordingStudioOauth::RedirectUriRules.staff_registered_uri_error(uri, allowed_schemes: [])
      refute_nil error, "staff with no custom schemes should reject #{uri}"
      assert_match(/https/, error)
    end
  end

  def test_staff_registered_accepts_https_loopback_and_configured_schemes
    [
      "https://app.example.com/callback",
      "http://localhost:6274/callback",
      "http://127.0.0.1:6274/callback",
      "http://[::1]:6274/callback",
      GROKBOT,
      CURSOR,
      "GROKBOT://mcp/oauth/callback",
      "Cursor://anysphere.cursor-mcp/oauth/callback"
    ].each do |uri|
      assert_nil RecordingStudioOauth::RedirectUriRules.staff_registered_uri_error(uri, allowed_schemes: DESKTOP_SCHEMES), uri
    end
  end

  def test_staff_registered_rejects_other_schemes_opaque_and_shape
    error_for = ->(uri) { RecordingStudioOauth::RedirectUriRules.staff_registered_uri_error(uri, allowed_schemes: DESKTOP_SCHEMES) }

    assert_match(/grokbot/, error_for.call("javascript://example.com/x"))
    assert_match(/grokbot/, error_for.call("myapp://host/callback"))
    refute_nil error_for.call("file://localhost/tmp")
    assert_match(/host/, error_for.call("grokbot:callback"))
    assert_match(/host/, error_for.call("javascript:alert(1)"))
    assert_match(/host/, error_for.call("data:text/plain,hi"))
    assert_match(/host/, error_for.call("vbscript:msgbox(1)"))
    assert_match(/fragment/, error_for.call("#{GROKBOT}#oops"))
    assert_match(/user info/, error_for.call("grokbot://user:pass@mcp/oauth/callback"))
    assert_match(/wildcard/, error_for.call("grokbot://*.mcp/oauth/callback"))
    assert_match(/https/, error_for.call("http://example.com/callback"))
    assert_equal "redirect URIs must be text", error_for.call(:not_text)
    assert_match(/blank/, error_for.call("  "))
    assert_match(/valid URIs/, error_for.call("not a uri"))
  end
end
