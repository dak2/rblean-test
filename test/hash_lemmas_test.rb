# frozen_string_literal: true

require "test_helper"

# Checks that the lemmas of RbLean.Ruby.Hash let simp prove what Ruby code relies on, without sorry.
class HashLemmasTest < Minitest::Test
  SOURCE = <<~LEAN
    import RbLean
    open RbLean.Ruby

    theorem merge_lets_the_override_win (base override : Hash String Int) (k : String) :
        (base.merge override)[k]? = override[k]?.or base[k]? := by simp

    theorem merge_keeps_keys (base override : Hash String Int) (k : String) (h : k ∈ base) :
        k ∈ base.merge override := by
      simp_all [Hash.mem_iff]
      cases override.get? k <;> simp_all

    theorem insert_then_get (h : Hash String Int) (k : String) (v : Int) : (h.insert k v)[k]? = some v := by simp
  LEAN

  def test_lemmas_prove_without_sorry
    %w[merge_lets_the_override_win merge_keeps_keys insert_then_get].each do |name|
      assert_empty LEAN.axioms(name, SOURCE) - %w[propext Classical.choice Quot.sound], name
    end
  end
end
