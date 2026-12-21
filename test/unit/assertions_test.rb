# frozen_string_literal: true

require_relative "../test_helper"

class AssertionsTest < Minitest::Test
  include RbLean::Test::Assertions

  FakeServer = Struct.new(:declarations, :found, :value) do
    def axioms(_name, _source)
      raise value if value.is_a?(Exception)

      value
    end

    def eval(_term, _source)
      raise value if value.is_a?(Exception)

      value
    end

    attr_reader :seed

    def counterexample(_name, _source, count:, random:)
      raise ArgumentError unless count == 100

      @seed = random.seed
      raise found if found.is_a?(Exception)

      found
    end

    def declaration_axioms(_source)
      raise declarations if declarations.is_a?(Exception)

      declarations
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
    error = RbLean::SourceError.new([RbLean::Message.new(severity: :error, text: "unsolved goals", span:)])
    with_axioms(error) do
      e = assert_raises(Minitest::Assertion) { assert_proves("theorem t : 1 = 2 := by\n  simp\n") }
      assert_equal "Lean reported errors:\n2:2: unsolved goals\n    simp", e.message
    end
  end

  def test_refute_proves
    with_axioms("u" => ["sorryAx"]) { refute_proves("x") }
    with_axioms("t" => []) do
      e = assert_raises(Minitest::Assertion) { refute_proves("x") }
      assert_equal "Expected Lean not to prove:\nx", e.message
    end
  end

  def test_assert_holds
    with_found(nil) { assert_holds("doubles", "") { 0 } }
    with_found([[0], 2]) do
      e = assert_raises(Minitest::Assertion) { assert_holds("doubles", "") { 0 } }
      assert_equal "doubles fails for inputs [0]: the block returned 2", e.message
    end
  end

  def test_assert_holds_uses_the_minitest_seed
    with_found(nil) { assert_holds("doubles", "") { 0 } }
    assert_equal Minitest.seed, @fake.seed
  end

  def test_assert_theorem
    with_value(%w[propext]) { assert_theorem("t") }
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

  def test_assert_holds_fails_when_lean_cannot_check
    with_found(RbLean::TermError.new("no values of T can be generated")) do
      e = assert_raises(Minitest::Assertion) { assert_holds("p", "") { 0 } }
      assert_equal "Lean could not check p:\nno values of T can be generated", e.message
    end
  end

  private

  def with_value(value)
    @fake = FakeServer.new(nil, nil, value)
    yield
  end

  def with_found(found)
    @fake = FakeServer.new(nil, found)
    yield
  end

  # Not Test.server: unit tests run without Lean.
  def lean_server = @fake

  def with_axioms(axioms)
    @fake = FakeServer.new(axioms)
    yield
  end
end
