# frozen_string_literal: true

require "test_helper"

class IntegrationAccessRecordingsTest < Minitest::Test
  Recording = Struct.new(:id, :created_at, keyword_init: true)

  def test_actor_access_recordings_returns_empty_without_actor
    assert_empty RecordingStudioOauth::Integration.actor_access_recordings(actor: nil)
  end

  def test_actor_access_recordings_composes_accessible_lookups
    actor = Object.new
    first_root = Object.new
    second_root = Object.new
    older = Recording.new(id: "a", created_at: Time.utc(2026, 1, 1))
    newer = Recording.new(id: "b", created_at: Time.utc(2026, 2, 1))
    duplicate = Recording.new(id: "a", created_at: Time.utc(2026, 1, 1))
    seen_roots = []

    passed_actor = nil
    RecordingStudioAccessible.stub(:root_recordings_for, lambda { |actor:|
      passed_actor = actor
      [first_root, second_root]
    }) do
      RecordingStudioAccessible.stub(:access_recordings_for_actor, lambda { |recording:, **|
        seen_roots << recording
        recording.equal?(first_root) ? [older, newer] : [duplicate]
      }) do
        result = RecordingStudioOauth::Integration.actor_access_recordings(actor: actor)

        assert_same actor, passed_actor
        assert_equal [first_root, second_root], seen_roots
        assert_equal %w[a b], result.map(&:id)
      end
    end
  end

  def test_actor_access_recordings_is_empty_without_roots
    RecordingStudioAccessible.stub(:root_recordings_for, []) do
      assert_empty RecordingStudioOauth::Integration.actor_access_recordings(actor: Object.new)
    end
  end

  def test_resolve_returns_no_access_when_there_are_no_candidates
    stub_connect_candidates([]) do
      result = RecordingStudioOauth::Integration.resolve_access_recording_for_actor(actor: Object.new)

      assert_nil result[:recording]
      assert_empty result[:candidates]
      assert_equal :no_access_recordings, result[:error]
    end
  end

  def test_resolve_auto_selects_the_only_candidate_when_id_is_omitted
    only = Recording.new(id: "only", created_at: Time.utc(2026, 1, 1))

    stub_connect_candidates([only]) do
      result = RecordingStudioOauth::Integration.resolve_access_recording_for_actor(actor: Object.new)

      assert_equal only, result[:recording]
      assert_equal [only], result[:candidates]
      assert_nil result[:error]
    end
  end

  def test_resolve_requires_a_choice_when_there_are_two_candidates
    first = Recording.new(id: "a", created_at: Time.utc(2026, 1, 1))
    second = Recording.new(id: "b", created_at: Time.utc(2026, 2, 1))

    stub_connect_candidates([first, second]) do
      result = RecordingStudioOauth::Integration.resolve_access_recording_for_actor(actor: Object.new)

      assert_nil result[:recording]
      assert_equal [first, second], result[:candidates]
      assert_equal :selection_required, result[:error]
    end
  end

  def test_resolve_uses_an_explicit_eligible_id
    first = Recording.new(id: "a", created_at: Time.utc(2026, 1, 1))
    second = Recording.new(id: "b", created_at: Time.utc(2026, 2, 1))

    stub_connect_candidates([first, second]) do
      result = RecordingStudioOauth::Integration.resolve_access_recording_for_actor(
        actor: Object.new,
        requested_access_recording_id: "b"
      )

      assert_equal second, result[:recording]
      assert_nil result[:error]
    end
  end

  def test_resolve_rejects_an_unknown_id_without_falling_back_to_the_only_candidate
    only = Recording.new(id: "only", created_at: Time.utc(2026, 1, 1))

    stub_connect_candidates([only]) do
      result = RecordingStudioOauth::Integration.resolve_access_recording_for_actor(
        actor: Object.new,
        requested_access_recording_id: "missing"
      )

      assert_nil result[:recording]
      assert_equal [only], result[:candidates]
      assert_equal :invalid_access_recording, result[:error]
    end
  end

  def stub_connect_candidates(candidates, &)
    RecordingStudioOauth::Integration.stub(:connect_access_recordings, candidates, &)
  end
end
