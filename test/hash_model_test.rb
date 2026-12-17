# frozen_string_literal: true

require "test_helper"

# Checks that RbLean.Ruby.Hash agrees with CRuby's Hash on generated inputs.
class HashModelTest < Minitest::Test
  SOURCE = <<~LEAN
    import RbLean
    open RbLean.Ruby

    def ofList (a : List (String × Int)) (r : Hash String Int) : Bool := Hash.ofList a == r
    def get (a : List (String × Int)) (k : String) (r : Option Int) : Bool := (Hash.ofList a)[k]? == r
    def keyP (a : List (String × Int)) (k : String) (r : Bool) : Bool := (Hash.ofList a).key? k == r
    def keys (a : List (String × Int)) (r : List String) : Bool := (Hash.ofList a).keys == r
    def size (a : List (String × Int)) (r : Nat) : Bool := (Hash.ofList a).size == r
    def insert (a : List (String × Int)) (k : String) (v : Int) (r : List String) : Bool :=
      ((Hash.ofList a).insert k v).keys == r
    def merge (a b : List (String × Int)) (r : Hash String Int) : Bool :=
      (Hash.ofList a).merge (.ofList b) == r
    def mergeKeys (a b : List (String × Int)) (r : List String) : Bool :=
      ((Hash.ofList a).merge (.ofList b)).keys == r
    def mergeWith (a b : List (String × Int)) (r : Hash String Int) : Bool :=
      (Hash.ofList a).mergeWith (fun _ x y => x - y) (.ofList b) == r
  LEAN

  def test_of_list
    assert_agrees("ofList", &:to_h)
  end

  def test_get
    assert_agrees("get") { |a, k| a.to_h[k] }
  end

  def test_key
    assert_agrees("keyP") { |a, k| a.to_h.key?(k) }
  end

  def test_keys
    assert_agrees("keys") { |a| a.to_h.keys }
  end

  def test_size
    assert_agrees("size") { |a| a.to_h.size }
  end

  def test_insert
    assert_agrees("insert") { |a, k, v| a.to_h.tap { it[k] = v }.keys }
  end

  def test_merge
    assert_agrees("merge") { |a, b| a.to_h.merge(b.to_h) }
  end

  def test_merge_keeps_the_order_of_keys
    assert_agrees("mergeKeys") { |a, b| a.to_h.merge(b.to_h).keys }
  end

  def test_merge_with_a_block
    assert_agrees("mergeWith") { |a, b| a.to_h.merge(b.to_h) { |_, x, y| x - y } }
  end

  private

  def assert_agrees(name, &)
    found = LEAN.counterexample(name, SOURCE, count: 200, &)
    assert_nil found, -> { "Hash.#{name} differs from CRuby: inputs #{found[0].inspect}, CRuby #{found[1].inspect}" }
  end
end
