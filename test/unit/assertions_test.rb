# frozen_string_literal: true

require_relative "../test_helper"

class AssertionsTest < Minitest::Test
  include RbLean::Test::Assertions

  FakeServer = Struct.new(:listed, :value, :source) do
    def axioms(_name, _source)
      raise value if value.is_a?(Exception)

      value
    end

    def eval(_term, _source)
      raise value if value.is_a?(Exception)

      value
    end

    def declarations(source)
      self.source = source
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

  def test_assert_proves_shows_the_lean_of_a_ruby_theorem
    theorem = RbLean.theorem(:t, "def x := 1") { |n: Nat| n + n == 2 * n }
    with_axioms("t" => []) { assert_proves(theorem) }
    assert_equal "def x := 1\n#{theorem.to_lean}", @fake.source
    with_axioms("t" => ["sorryAx"]) do
      e = assert_raises(Minitest::Assertion) { assert_proves(theorem) }
      assert_equal "Proofs depend on axioms beyond propext, Classical.choice, Quot.sound:\nt: sorryAx\n\n#{theorem.to_lean.chomp}", e.message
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
    @fake = FakeServer.new({ "rblean_test_statement" => [] }, %w[propext])
    assert_theorem("t")
    with_value(%w[propext sorryAx]) do
      e = assert_raises(Minitest::Assertion) { assert_theorem("t") }
      assert_equal "t depends on axioms beyond propext, Classical.choice, Quot.sound: sorryAx", e.message
    end
    with_value(RbLean::TermError.new("unknown constant 'u'")) do
      e = assert_raises(Minitest::Assertion) { assert_theorem("u") }
      assert_equal "Lean could not find u:\nunknown constant 'u'", e.message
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

  def counterexample_text(_theorem) = nil

  def with_axioms(axioms)
    @fake = FakeServer.new(axioms)
    yield
  end
end
