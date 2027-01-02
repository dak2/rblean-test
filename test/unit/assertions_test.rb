# frozen_string_literal: true

require_relative "../test_helper"

class AssertionsTest < Minitest::Test
  include RbLean::Test::Assertions

  FakeServer = Struct.new(:listed, :value) do
    def eval(_term, _source)
      raise value if value.is_a?(Exception)

      value
    end

    def declarations(_source)
      declaration_axioms(nil).map { |name, axioms| RbLean::Declaration.new(name:, axioms:, proof: name != "definition") }
    end

    def declaration_axioms(_source)
      raise listed if listed.is_a?(Exception)

      listed
    end
  end

  def test_assert_proves_passes_with_standard_axioms
    with_axioms("t" => [], "u" => %w[propext Classical.choice Quot.sound]) do
      assert_proves("")
    end
  end

  def test_assert_proves_fails_on_sorry
    with_axioms("t" => [], "u" => ["sorryAx"]) do
      e = assert_raises(Minitest::Assertion) { assert_proves("") }
      assert_equal "Proofs depend on axioms beyond propext, Classical.choice, Quot.sound:\nu: sorryAx", e.message
    end
  end

  def test_assert_proves_takes_a_lemma_only_with_a_ruby_theorem
    with_axioms("t" => []) do
      assert_raises(ArgumentError) { assert_proves("", lemma: RbLean.theorem(:t) { 1 + 1 == 2 }) }
      assert_raises(ArgumentError) { assert_proves(RbLean.theorem(:t) { 1 + 1 == 2 }, allow_vacuous: true) }
    end
  end

  def test_assert_proves_fails_without_a_proof
    [{}, { "definition" => [] }].each do |axioms|
      with_axioms(axioms) do
        e = assert_raises(Minitest::Assertion) { assert_proves("") }
        assert_match(/\ALean found nothing to prove/, e.message)
      end
    end
    with_axioms("definition" => [], "t" => []) { assert_proves("") }
  end

  def test_assert_proves_fails_on_errors
    span = RbLean::Span.new(start: RbLean::Position.new(line: 1, column: 22), stop: RbLean::Position.new(line: 1, column: 28))
    error = RbLean::SourceError.new([RbLean::Message.new(severity: :error, text: "decide failed", span:)])
    with_axioms(error) do
      e = assert_raises(Minitest::Assertion) { assert_proves("") }
      assert_equal "Lean reported errors:\n1:22: decide failed", e.message
    end
  end

  def test_lean_errors_show_the_source_line
    span = RbLean::Span.new(start: RbLean::Position.new(line: 2, column: 2), stop: RbLean::Position.new(line: 2, column: 6))
    error = RbLean::SourceError.new([RbLean::Message.new(severity: :error, text: "unsolved goals\n⊢ 1 = 2", span:)])
    with_axioms(RbLean::SourceError.new(error.errors * 2)) do
      e = assert_raises(Minitest::Assertion) { assert_proves("theorem t : 1 = 2 := by\n  simp\n") }
      assert_equal "Lean reported errors:\n2:2: simp\nunsolved goals\n⊢ 1 = 2\n\n2:2: simp\nunsolved goals\n⊢ 1 = 2", e.message
    end
  end

  def test_assert_theorem
    with_axioms("rblean_test_theorem" => %w[propext]) { assert_theorem("t") }
    with_axioms("rblean_test_theorem" => %w[propext sorryAx]) do
      e = assert_raises(Minitest::Assertion) { assert_theorem("t") }
      assert_equal "t depends on axioms beyond propext, Classical.choice, Quot.sound: sorryAx", e.message
    end
    with_axioms("rblean_test_theorem" => [], "rblean_test_statement" => ["sorryAx"]) do
      e = assert_raises(Minitest::Assertion) { assert_theorem("t", statement: "sorry") }
      assert_equal "The statement of t uses sorry or an axiom: sorry", e.message
    end
  end

  def test_assert_lean_equal
    with_value(6) { assert_lean_equal(6, "Nat.gcd 12 18") }
    with_value(6) do
      e = assert_raises(Minitest::Assertion) { assert_lean_equal(7, "Nat.gcd 12 18") }
      assert_equal "Expected: 7\n  Actual: 6", e.message
    end
  end

  def test_assert_lean_equal_fails_when_lean_cannot_evaluate
    with_value(RbLean::TermError.new("unknown identifier 'f'")) do
      e = assert_raises(Minitest::Assertion) { assert_lean_equal(1, "f") }
      assert_equal "Lean could not evaluate f:\nunknown identifier 'f'", e.message
    end
  end

  private

  def with_value(value)
    @fake = FakeServer.new(nil, value)
    yield
  end

  # Not Test.server: unit tests run without Lean.
  def lean_server = @fake

  def with_axioms(axioms)
    @fake = FakeServer.new(axioms)
    yield
  end
end
