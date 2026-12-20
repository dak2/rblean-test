# frozen_string_literal: true

require_relative "../test_helper"

class ConfigurationTest < Minitest::Test
  # Not the shared server: integration tests in the same process may have started it.
  def setup
    @saved = RbLean::Test.instance_variable_get(:@server)
    RbLean::Test.instance_variable_set(:@server, nil)
  end

  def teardown
    RbLean::Test.instance_variable_set(:@server, @saved)
  end

  def test_timeout
    before = RbLean::Test.timeout
    RbLean::Test.timeout = 120
    assert_equal 120, RbLean::Test.timeout
  ensure
    RbLean::Test.timeout = before
  end

  def test_scratch
    before = RbLean::Test.scratch
    RbLean::Test.scratch = 4
    assert_equal 4, RbLean::Test.scratch
  ensure
    RbLean::Test.scratch = before
  end

  def test_settings_are_fixed_once_the_server_starts
    RbLean::Test.instance_variable_set(:@server, Object.new)
    e = assert_raises(RbLean::Error) { RbLean::Test.timeout = 1 }
    assert_equal "set RbLean::Test.timeout before the first assertion", e.message
    assert_raises(RbLean::Error) { RbLean::Test.project = "lean" }
  end
end
