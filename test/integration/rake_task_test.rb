# frozen_string_literal: true

require_relative "../test_helper"
require "rblean/test/rake_task"
require "open3"
require "tmpdir"

class RakeTaskIntegrationTest < Minitest::Test
  include TestHelper

  def setup
    skip "lean not found" unless lean_available?
    skip "lake check needs Linux" unless RUBY_PLATFORM.include?("linux")
    skip "lake check needs bwrap" unless system("command -v bwrap > /dev/null 2>&1")
    @rake = Rake::Application.new
    Rake.application = @rake
  end

  def test_passes_on_proofs
    with_project("theorem two : 1 + 1 = 2 := rfl") do |dir|
      RbLean::Test::RakeTask.new(project: dir)
      out, = capture_io { @rake["lean:check"].invoke }
      assert_includes out, "accepts"
    end
  end

  def test_fails_on_sorry
    with_project("theorem bad : 1 = 2 := sorry") do |dir|
      RbLean::Test::RakeTask.new("proofs", project: dir)
      e = assert_raises(RuntimeError) { capture_io { @rake["proofs"].invoke } }
      assert_equal "lake check failed", e.message
    end
  end

  private

  def with_project(source)
    lean = RbLean.toolchain.lean
    version = IO.popen([lean, "--version"], &:read)[/version (\S+?),?\s/, 1]
    Dir.mktmpdir("rblean-test-lake") do |dir|
      File.write(File.join(dir, "lakefile.toml"), "name = \"demo\"\ndefaultTargets = [\"Demo\"]\n\n[[lean_lib]]\nname = \"Demo\"\n")
      File.write(File.join(dir, "lean-toolchain"), "leanprover/lean4:v#{version}\n")
      File.write(File.join(dir, "Demo.lean"), "#{source}\n")
      out, status = Open3.capture2e(File.join(File.dirname(lean), "lake"), "build", chdir: dir)
      raise "lake build failed: #{out}" unless status.success?

      yield dir
    end
  end
end
