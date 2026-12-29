# Next steps

In priority order. Goal: a green test means what its reader thinks, and a red one says why.

1. **Make `assert_theorem` one Lean call.** `lean_theorem_failure` calls `axioms`, then `declaration_axioms`. Each needs another file header, so Lean reloads the project every time: 1.9 s per assertion. `axioms` also hides a broken import behind "`#print axioms` gave 0 results".
   Do: drop the `axioms` call. The check theorem `:= @name` depends on every axiom that `name` does, so its own axioms are enough. Measured: 0.04 s, and a broken import is reported as such.
2. **Fail on contradictory hypotheses in Lean text and `assert_theorem`.** `theorem t (n : Nat) (h : n > 5) (h2 : n < 3) : n = 100 := by omega` passes `assert_proves`, although it says nothing about any `n`.
   Do: for each proof, ask Lean whether `grind` proves `False` from its hypotheses. Needs an RbLean API. Skip a theorem whose conclusion is `False`, and offer an opt-out for a lemma such as `p ∧ ¬p → q`.
3. **Compare Ruby with Lean on chosen values in one assertion.** Today: `bind`, a loop and `assert_equal`, whose failure names neither side.
   Do: `assert_matches_lean("double", "import Double", [[0], [1]]) { |n| double(n) }`, failing with "for 1: Lean gives 2, Ruby gives 3". The user lists the values; none are random.
4. **Document setup and CI.** `lake new` leaves a nested `.git`, and `lake build` succeeds with `sorry` in a proof that no test names; `lake build --wfail` does not.

Not now:

- `autoImplicit false` for Lean text: it would reject text that `lake build` accepts.
- Requiring `statement:`: worth it, but breaking, so decide it apart.
- More tactics or Ruby syntax for theorems: RbLean's job.
