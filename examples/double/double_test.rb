# frozen_string_literal: true

require "rblean/test"
require "minitest/autorun"
require_relative "double"

RbLean::Test.project = File.join(__dir__, "lean")
RbLean::Test.scratch = 2

class DoubleTest < Minitest::Test
  include RbLean::Test::Assertions

  parallelize_me!

  def test_lean_proof
    assert_proves(<<~LEAN)
      import Double
      theorem double_pos (n : Nat) (h : 0 < n) : 0 < double n := by
        unfold double; omega
    LEAN
  end

  def test_lean_file_proof
    assert_theorem("double_even", "import Double")
  end

  def test_ruby_matches_lean
    assert_holds("isDouble", "import Double") { |n| double(n) }
  end

  def test_lean_value
    assert_lean_equal(42, "double 21", "import Double")
  end
end
