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

  def test_proves_a_theorem_written_in_ruby
    sub_add = RbLean.theorem(:sub_add) { |n: Nat, m: Nat| n - m + m == n }
    assert_proves(sub_add.where { m <= n })
    e = assert_raises(Minitest::Assertion) { assert_proves(sub_add) }
    assert_match(/\ALean reported errors:\n4:2: grind\n`grind` has failed.*\n\ntheorem sub_add \(n : Nat\) \(m : Nat\) :\n/m, e.message)
    assert_match(/\n\nThe theorem is false for n = 0, m = 1\.\z/, e.message)
    e = assert_raises(Minitest::Assertion) { assert_proves(sub_add.by("sorry")) }
    assert_match(/^sub_add: sorryAx$/, e.message)
  end

  def test_proves_a_ruby_theorem_about_a_lean_definition
    source = "def double (n : Nat) : Nat := 2 * n"
    assert_proves(RbLean.theorem(:double_add, source) { |n: Nat| double(n) == n + n })
    e = assert_raises(Minitest::Assertion) { assert_proves(RbLean.theorem(:t, source) { |n: Nat| duble(n) == n + n }) }
    assert_match(/`duble` is unknown/, e.message)
  end

  def test_shows_no_counterexample_when_lean_finds_none
    unproved = RbLean.theorem(:t) { |n: Nat| n + n == 2 * n }.by("rfl")
    undecidable = RbLean.theorem(:t) { |n: Nat| Exists { |k| n == 2 * k } }
    [unproved, undecidable].each do |theorem|
      e = assert_raises(Minitest::Assertion) { assert_proves(theorem) }
      assert_equal theorem.to_lean.chomp, e.message[-theorem.to_lean.chomp.size..]
    end
    e = assert_raises(Minitest::Assertion) { assert_proves(RbLean.theorem(:t) { 1 == 2 }) }
    assert_match(/\n\nThe theorem is false\.\z/, e.message)
  end

  def test_rejects_a_source_without_a_proof
    ["", "-- todo", "def x := 1", "#eval 1", "example : Nat := 1"].each do |source|
      e = assert_raises(Minitest::Assertion, source) { assert_proves(source) }
      assert_match(/\ALean found nothing to prove/, e.message)
    end
  end

  def test_rejects_an_example_by_native_decide
    e = assert_raises(Minitest::Assertion) { assert_proves("example : 10 < 20 := by native_decide") }
    assert_match(/^example: .*native_decide/, e.message)
  end

  def test_reports_lean_errors
    e = assert_raises(Minitest::Assertion) { assert_proves("theorem t : 1 = 2 := by decide") }
    assert_match(/\ALean reported errors:\n1:24: theorem t : 1 = 2 := by decide\nTactic `decide` proved/, e.message)
  end

  def test_rejects_sorry
    ["theorem t : 1 = 2 := sorry", "example : 1 = 2 := sorry"].each do |source|
      e = assert_raises(Minitest::Assertion) { assert_proves(source) }
      assert_match(/\AProofs depend on axioms beyond .*: sorryAx\z/m, e.message)
    end
  end

  def test_rejects_own_axioms
    e = assert_raises(Minitest::Assertion) { assert_proves("axiom bad : 1 = 2\ntheorem t : 1 = 2 := bad") }
    assert_match(/^t: bad$/, e.message)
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

  def test_theorem_rejects_what_is_not_a_theorem
    e = assert_raises(Minitest::Assertion) { assert_theorem("Nat.add") }
    assert_match(/\ANat.add is not a theorem:\n/, e.message)
    e = assert_raises(Minitest::Assertion) { assert_theorem("t", "theorem t : 1 = 1 := rfl\ntheorem u : 1 = 2 := by decide") }
    assert_match(/\ALean reported errors:\n2:24: theorem u/, e.message)
  end

  def test_theorem_statement
    source = "namespace A\ntheorem t {n : Nat} : n + 0 = n := rfl"
    assert_theorem("t", source, statement: "∀ n : Nat, n + 0 = n -- comment")
    assert_theorem("congrArg")
    e = assert_raises(Minitest::Assertion) { assert_theorem("t", source, statement: "∀ n : Nat, n + 1 = n") }
    assert_match(/\At does not prove ∀ n : Nat, n \+ 1 = n:\nType mismatch/, e.message)
    e = assert_raises(Minitest::Assertion) { assert_theorem("t", source, statement: "∀ n, typo n = 0") }
    assert_match(/Unknown identifier `typo`/, e.message)
    assert_raises(Minitest::Assertion) { assert_theorem("t", source, statement: "sorry") }
  end
end
