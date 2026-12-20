# frozen_string_literal: true

require_relative "../test_helper"

class AssertionsTest < Minitest::Test
  include RbLean::Test::Assertions

  FakeServer = Struct.new(:axioms, :found) do
    def counterexample(_name, _source, count:)
      raise ArgumentError unless count == 100

      found
    end

    def declaration_axioms(_source)
      raise axioms if axioms.is_a?(Exception)

      axioms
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

  private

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
