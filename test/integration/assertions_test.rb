# frozen_string_literal: true

require_relative "../test_helper"

class AssertionsIntegrationTest < Minitest::Test
  include TestHelper
  include RbLean::Test::Assertions

  def setup
    skip "lean not found" unless lean_available?
  end

  def test_proves
    assert_proves("theorem double_even (n : Nat) : (2 * n) % 2 = 0 := by omega")
    assert_proves("example (p : Prop) : p ∨ ¬p := Classical.em p")
  end

  def test_reports_lean_errors
    e = assert_raises(Minitest::Assertion) { assert_proves("theorem t : 1 = 2 := by decide") }
    assert_match(/\ALean reported errors:\n1:24: Tactic `decide` proved/, e.message)
    assert e.message.end_with?("\n  theorem t : 1 = 2 := by decide"), e.message
  end

  def test_rejects_sorry
    refute_proves("theorem t : 1 = 2 := sorry")
    refute_proves("example : 1 = 2 := sorry")
  end

  def test_rejects_own_axioms
    refute_proves("axiom bad : 1 = 2\ntheorem t : 1 = 2 := bad")
  end

  def test_holds
    source = "def doubles (n m : Nat) : Bool := m == 2 * n"
    assert_holds("doubles", source) { |n| n * 2 }
    e = assert_raises(Minitest::Assertion) { assert_holds("doubles", source) { |n| n + 2 } }
    assert_equal "doubles fails for inputs [0]: the block returned 2", e.message
    e = assert_raises(Minitest::Assertion) { assert_holds("missing", source) { 0 } }
    assert_match(/\ALean could not check missing:\n/, e.message)
  end

  def test_holds_with_precondition
    source = "def halves (n : Nat) (_ : n % 2 = 0) (m : Nat) : Bool := 2 * m == n"
    assert_holds("halves", source) { |n| n / 2 }
    e = assert_raises(Minitest::Assertion) { assert_holds("halves", source) { |n| (n / 2) + 1 } }
    assert_equal "halves fails for inputs [0]: the block returned 1", e.message
  end

  def test_lean_equal
    assert_lean_equal(6, "Nat.gcd 12 18")
    assert_lean_equal({ "x" => 1 }, "p", <<~LEAN)
      import Lean
      structure P where
        x : Nat
      deriving Lean.ToJson
      def p : P := { x := 1 }
    LEAN
    e = assert_raises(Minitest::Assertion) { assert_lean_equal(1, "undefinedName") }
    assert_match(/\ALean could not evaluate undefinedName:\n/, e.message)
  end

  def test_theorem
    source = "theorem t : 1 + 1 = 2 := rfl\ntheorem u : 1 = 2 := sorry"
    assert_theorem("t", source)
    e = assert_raises(Minitest::Assertion) { assert_theorem("u", source) }
    assert_equal "u depends on axioms beyond propext, Classical.choice, Quot.sound: sorryAx", e.message
    e = assert_raises(Minitest::Assertion) { assert_theorem("missing", source) }
    assert_match(/\ALean could not find missing:\n/, e.message)
  end
end
