# frozen_string_literal: true

require_relative "../test_helper"
require "open3"

# Not in this process: the example sets RbLean::Test.project, and the shared server allows one project.
class ExampleIntegrationTest < Minitest::Test
  include TestHelper

  DIR = File.expand_path("../../examples/double", __dir__)

  def setup
    skip "lean not found" unless lean_available?
  end

  def test_double
    lake = File.join(File.dirname(RbLean.toolchain.lean), "lake")
    out, status = Open3.capture2e(lake, "build", chdir: File.join(DIR, "lean"))
    assert status.success?, out

    out, status = Open3.capture2e(RbConfig.ruby, "-I", File.expand_path("../../lib", __dir__), "double_test.rb", chdir: DIR)
    assert status.success?, out
    assert_includes out, "4 runs, 4 assertions, 0 failures, 0 errors"
  end
end
