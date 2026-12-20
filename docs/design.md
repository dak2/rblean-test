# Design

## Principles

- **Lean first, Ruby-test-friendly.** Proofs are plain Lean that `lake build` accepts as is, and failures report Lean's errors, goals and axioms unchanged. Only the interface is Ruby: assertions in Minitest test methods, run with `rake test`.

- **RbLean is the core.** Every assertion is a thin call to an [RbLean](https://github.com/dak2/rblean) API. When an assertion needs something RbLean lacks, add it to RbLean.
- **One server per test process.** Starting Lean is slow, so the first assertion starts an RbLean server and the process exit stops it.
- **Name what is proved.** An assertion that tests Ruby code on generated values never reads like one that proves a theorem.

## Non-goals

- **Lean models of Ruby.** Definitions such as a Lean `Hash` belong to the user's Lake project or a separate package.
- **Translating Ruby to Lean.** The user writes the Lean side; rblean-test connects it to Ruby.
- **Talking to Lean directly.** LSP, processes and toolchains are RbLean's job.
