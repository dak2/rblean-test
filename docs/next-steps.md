# Next steps after 0.8.0

In priority order. Goal: a green test means what its reader thinks, then a true everyday theorem passes without Lean knowledge.

1. **Require `statement:` in `assert_theorem`.** Breaking. Without it, `theorem double_even : True := trivial` passes, and so does a theorem that gained a hypothesis.
   Do: make the keyword required and reject `nil`, so `STATEMENTS[:typo]` does not pass. No opt-out: `assert_proves` and `lake build --wfail` already check a proof without a name.
2. **Find contradictions behind a name or inside a type.** In RbLean (`lib/rblean/axioms.lean`). These pass today:
   - `def Valid (n : Nat) : Prop := n > 5 ∧ n < 3` with `(h : Valid n)`, although `RbLean.theorem` with `.where { Valid(n) }` fails.
   - `(c : {n : Nat // n > 5 ∧ n < 3})`, and a structure with contradictory proof fields.
   Do: let `grind` unfold the definitions that the hypotheses name, and drop the early return when no binder is a proof. Measure the cost on theorems that are not vacuous.
3. **Prove everyday division.** In RbLean (`RbLean.theorem`). `total <= (total + per - 1) / per * per` where `per > 0` is true, but fails with "the default tactics are not enough" and no step to look at.
   Do: for each `a / b` or `a % b` in the theorem, give `grind` `Nat.div_add_mod a b` and `Nat.mod_lt a`. This proves the example by hand.
4. **Call Lean once in `assert_matches_lean`.** Each input is a Lean request of about 40 ms; one `eval` over 100 inputs takes 32 ms in all. Needs a batched call in RbLean.
5. **Show a real example.** Replace `examples/double` with everyday Ruby code, such as pagination. Correct the README: a new test process rebuilds a changed `.lean` file itself.

Not now:

- A report of untested theorems: it would flag every helper lemma.
- RBS: RbLean's gem has to ship its `sig/` first.
- 1.0: after 1 to 4 settle the API.
