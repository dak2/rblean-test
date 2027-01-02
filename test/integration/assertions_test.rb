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
    assert_equal "sub_add is false for n = 0, m = 1\n\n#{sub_add.to_lean}", e.message
    e = assert_raises(Minitest::Assertion) { assert_proves(sub_add.where { m <= n }.by("sorry")) }
    assert_match(/\Asub_add is proved only by assuming sorryAx\n\ntheorem sub_add/, e.message)
  end

  def test_shows_no_counterexample_when_lean_finds_none
    unproved = RbLean.theorem(:t) { |n: Nat| n + n == 2 * n }.by("rfl")
    undecidable = RbLean.theorem(:t) { |n: Nat| Exists { |k| n == 2 * k } }
    [unproved, undecidable].each do |theorem|
      e = assert_raises(Minitest::Assertion) { assert_proves(theorem) }
      assert_match(/\At is not proved: /, e.message)
    end
  end

  def test_proves_a_ruby_theorem_about_a_lean_definition
    double = "def double (n : Nat) : Nat := 2 * n"
    assert_proves(RbLean.theorem(:double_add, double) { |n: Nat| double(n) == n + n })
    e = assert_raises(Minitest::Assertion) { assert_proves(RbLean.theorem(:t, "#{double}x") { |n: Nat| double(n) == n + n }) }
    assert_match(/\ALean reported errors:\n1:\d+: def double.*\nUnknown identifier `nx`/, e.message)
  end

  def test_rejects_an_unknown_name_in_a_ruby_theorem
    e = assert_raises(Minitest::Assertion) { assert_proves(RbLean.theorem(:t) { |xs: List[Integer]| xs.reverse.reverse == xs }) }
    assert_match(/\ALean rejected t:\nUnknown identifier `Integer`/, e.message)
  end

  def test_proves_a_ruby_theorem_with_a_lemma
    source = "def reverse : List Nat → List Nat\n  | [] => []\n  | x :: xs => reverse xs ++ [x]"
    twice = RbLean.theorem(:reverse_twice, source) { |xs: List[Nat]| reverse(reverse(xs)) == xs }
    joined = RbLean.theorem(:reverse_joined, source) { |xs: List[Nat], ys: List[Nat]| reverse([*xs, *ys]) == [*reverse(ys), *reverse(xs)] }
    assert_proves(twice, lemma: joined)
    e = assert_raises(Minitest::Assertion) { assert_proves(twice) }
    assert_match(/\Areverse_twice is not proved: /, e.message)
    e = assert_raises(Minitest::Assertion) { assert_proves(twice, lemma: joined.by("sorry")) }
    assert_match(/\Areverse_joined is proved only by assuming sorryAx/, e.message)
  end

  def test_rejects_a_ruby_theorem_whose_conditions_contradict
    positive = RbLean.theorem(:t) { |n: Int| n + 1 > 1 }.where { n > 0 } # rubocop:disable Style/NumericPredicate
    assert_proves(positive)
    e = assert_raises(Minitest::Assertion) { assert_proves(positive.where { n < 0 }) } # rubocop:disable Style/NumericPredicate
    assert_match(/\ALean rejected t:\nno values satisfy the conditions of t: n > 0, n < 0\n\ntheorem t/, e.message)
    assert_proves(RbLean.theorem(:t) { |_n: Int| false }.where { _n > 0 && _n < 0 }) # rubocop:disable Style/NumericPredicate
  end

  def test_rejects_a_lean_theorem_whose_hypotheses_contradict
    vacuous = "theorem t (n : Nat) (h : n > 5) (h' : n < 3) : n = 100 := by omega"
    message = "No values satisfy the hypotheses of t: its proof says nothing. If intended, conclude `False` or pass allow_vacuous: true"
    e = assert_raises(Minitest::Assertion) { assert_proves(vacuous) }
    assert_equal message, e.message
    e = assert_raises(Minitest::Assertion) { assert_theorem("t", vacuous, statement: "∀ n : Nat, n > 5 → n < 3 → n = 100") }
    assert_equal message, e.message
    assert_proves(vacuous, allow_vacuous: true)
    assert_theorem("t", vacuous, allow_vacuous: true)
    on_purpose = vacuous.sub("n = 100", "False")
    assert_proves(on_purpose)
    assert_theorem("t", on_purpose)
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
    assert_equal "Lean could not find missing:\nUnknown identifier `missing`", e.message
  end

  def test_theorem_rejects_what_is_not_a_theorem
    e = assert_raises(Minitest::Assertion) { assert_theorem("Nat.add") }
    assert_match(/\ANat.add is not a theorem:\n/, e.message)
    e = assert_raises(Minitest::Assertion) { assert_theorem("t", "theorem t : 1 = 1 := rfl\ntheorem u : 1 = 2 := by decide") }
    assert_match(/\ALean reported errors:\n2:24: theorem u/, e.message)
  end

  def test_theorem_shows_errors_in_the_source
    { "import Missing" => "unknown module prefix 'Missing'", "theorem t : 1 = 1 := rfl\n/- open" => "unterminated comment" }.each do |source, error|
      e = assert_raises(Minitest::Assertion) { assert_theorem("t", source) }
      assert_match(/\ALean reported errors:\n.*#{error}/m, e.message)
    end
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

  def test_matches_lean
    source = "def double (n : Nat) := n + n"
    assert_matches_lean("double", [0, 1, 2**64], source) { |n| 2 * n }
    assert_matches_lean("Nat.gcd", [[12, 18], [0, 5]]) { |n, m| n.gcd(m) }
    e = assert_raises(Minitest::Assertion) { assert_matches_lean("Nat.sub", [[2, 1], [1, 2]]) { |n, m| n - m } }
    assert_equal "Ruby differs from Lean on Nat.sub(1, 2):\nExpected: 0\n  Actual: -1", e.message
    e = assert_raises(Minitest::Assertion) { assert_matches_lean("double", []) { it } }
    assert_equal "No values to compare double on", e.message
  end

  def test_matches_lean_on_lists_and_none
    source = "def first (xs : List Nat) : Option Nat := xs.head?"
    assert_matches_lean("first", [[[1, 2]], [[]]], source, &:first)
  end

  def test_matches_lean_fails_when_lean_cannot_evaluate
    e = assert_raises(Minitest::Assertion) { assert_matches_lean("missing", [1]) { it } }
    assert_match(/\ALean could not evaluate missing:\n/, e.message)
    e = assert_raises(Minitest::Assertion) { assert_matches_lean("Nat.succ", [-1]) { it } }
    assert_match(/\ALean could not evaluate Nat.succ\(-1\):\n/, e.message)
  end
end
