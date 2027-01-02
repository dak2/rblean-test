# rblean-test

Prove Lean theorems in Ruby tests. Built on [RbLean](https://github.com/dak2/rblean).

## Requirements

- Lean, installed with [elan](https://github.com/leanprover/elan).
- Ruby 4.0 or later.

## Installation

```ruby
# Gemfile
gem "rblean-test", group: :test
```

## Usage

Include `RbLean::Test::Assertions` in a Minitest test case.

```ruby
require "rblean/test"
require "minitest/autorun"

class DoubleTest < Minitest::Test
  include RbLean::Test::Assertions

  def test_double_is_even
    assert_proves(<<~LEAN)
      theorem double_even (n : Nat) : (2 * n) % 2 = 0 := by omega
    LEAN
  end

  def test_one_is_not_two
    assert_proves("theorem one_ne_two : ¬ (1 = 2) := by decide")
  end
end
```

`assert_proves` passes when Lean reports no error, the source proves at least one proposition, and every declaration depends only on `propext`, `Classical.choice` and `Quot.sound`. To check that a statement is false, prove its negation. `sorry` or an axiom of your own fails it:

```
Lean reported errors:
1:24: theorem t : 1 = 2 := by decide
Tactic `decide` proved that the proposition
  1 = 2
is false
```

```
Proofs depend on axioms beyond propext, Classical.choice, Quot.sound:
t: sorryAx
```

### Write the theorem in Ruby

`assert_proves` also takes an [`RbLean.theorem`](https://github.com/dak2/rblean#prove-a-theorem-written-in-ruby), whose block is translated to Lean, not run. Read this one as "for all natural numbers `n` and `m` with `m <= n`, `n - m + m == n`":

```ruby
def test_sub_add
  assert_proves(RbLean.theorem(:sub_add) { |n: Nat, m: Nat| n - m + m == n }.where { m <= n })
end
```

A failure says why the theorem is not proved, then shows its Lean. Without the `where`:

```
sub_add is false for n = 0, m = 1

theorem sub_add (n : Nat) (m : Nat) :
    n - m + m = n := by
  first
  | grind
  | (simp_all; done)
  | (induction n generalizing m <;> grind)
  | (induction m generalizing n <;> grind)
```

The values only explain a failure: a test passes by a proof alone.

A test also fails when Lean proves that the `where` conditions contradict each other, such as `n > 5 && n < 3`: such a theorem holds for no values at all. To prove the contradiction on purpose, give the theorem `false` as its conclusion.

The proof is RbLean's own; give other tactics with `by`, and theorems that the proof needs with `lemma:`:

```ruby
assert_proves(reverse_twice, lemma: reverse_joined)
```

To use your own Lean definitions, pass their source, or an `import`, after the name. Only the theorem and its lemmas are checked for `sorry` and axioms, not every declaration of that source.

Operators and methods keep Lean's meaning: `3 - 5` on `Nat` is `0`. See [where it differs from Ruby's](https://github.com/dak2/rblean#prove-a-theorem-written-in-ruby).

### Check a proof in a Lean file

Keep proofs in the Lake project's `.lean` files and check them by name. `assert_theorem` passes when the theorem proves `statement` and depends only on the three standard axioms.

```ruby
RbLean::Test.project = "lean"

def test_double_even
  assert_theorem("double_even", "import Double", statement: "∀ n, double n % 2 = 0")
end
```

Without `statement`, a theorem changed to prove something weaker still passes.

### Contradictory hypotheses

A theorem whose hypotheses contradict each other holds for no values, so a typo in one lets a proof of anything pass. `assert_proves` and `assert_theorem` fail when Lean finds such a contradiction:

```
No values satisfy the hypotheses of t: its proof says nothing. If intended, conclude `False` or pass allow_vacuous: true
```

Lean does not find every contradiction.

### Compare a Lean value

`assert_lean_equal` evaluates a Lean term, after an optional source, and compares its value with `assert_equal`. Values come back through `Lean.ToJson`, mapped as in [RbLean's `eval`](https://github.com/dak2/rblean#evaluate-a-lean-term).

```ruby
assert_lean_equal(6, "Nat.gcd 12 18")
```

When Lean cannot evaluate the term, the assertion fails with Lean's error.

### Compare a Ruby method with a Lean function

`assert_matches_lean` calls a Lean function on the values you list and fails on the first one where the block returns something else.

```ruby
def test_double
  assert_matches_lean("double", [0, 1, 2**64], "import Double") { |n| double(n) }
end
```

An array holds the arguments of one call, so wrap an argument that is itself an array: `[[12, 18]]` calls a function with two numbers, `[[[12, 18]]]` with one list. Only the listed values are checked; the Ruby method itself is not proved.

### Server

All assertions share one Lean server, started by the first one and stopped after the tests. `RbLean::Test.server` returns it, for RbLean calls without an assertion, such as [`bind`](https://github.com/dak2/rblean#call-lean-functions-from-ruby).

### Use a Lake project

Create one in your repository's `lean` directory:

```sh
mkdir lean && cd lean
lake init double lib
```

Write definitions and proofs in `lean/Double.lean`, then build them. `--wfail` fails on warnings, so `sorry` does not pass:

```sh
lake build --wfail
```

Set `RbLean::Test.project` before the first assertion to import the project's modules. Build again after changing a `.lean` file.

```ruby
RbLean::Test.project = "lean"
```

`RbLean::Test.scratch` sets how many Lean calls run at once (default 1). Raise it with Minitest's `parallelize_me!`.

`RbLean::Test.timeout` sets the seconds each Lean call may take (default 60), for example when the project imports a large library.

### Re-check every proof with the kernel

Assertions use Lean's language server. For the final word, `RbLean::Test::RakeTask` defines `rake lean:check`, which runs `lake check` on the Lake project through [`RbLean.check`](https://github.com/dak2/rblean#verify-a-whole-project). It needs Linux with [bubblewrap](https://github.com/containers/bubblewrap). Run it in CI.

```ruby
# Rakefile
require "rblean/test/rake_task"

RbLean::Test::RakeTask.new(project: "lean")  # paranoid: true for lake check --paranoid
```

### Run in GitHub Actions

This assumes a `test` task and `lean:check` in the Rakefile. elan installs the Lean version in `lean/lean-toolchain`.

```yaml
name: CI
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: ruby/setup-ruby@v1
        with:
          ruby-version: "4.0"
          bundler-cache: true
      - name: Install Lean
        run: |
          curl -sSfL https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh | sh -s -- -y --default-toolchain stable
          echo "$HOME/.elan/bin" >> "$GITHUB_PATH"
      - name: Install bubblewrap (for lean:check)
        run: |
          sudo apt-get update && sudo apt-get install -y bubblewrap
          # Ubuntu 24.04 blocks the sandbox by default.
          sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0
      - run: lake build --wfail
        working-directory: lean
      - run: bundle exec rake test
      - run: bundle exec rake lean:check
```

## Example

[examples/double](examples/double) connects a Lean definition, its proof and a Ruby implementation in one test file.

## Design

See [docs/design.md](docs/design.md).

## Development

```sh
bundle install
bundle exec rake test   # integration tests skip without Lean
bundle exec rubocop
```

## License

[MIT](LICENSE.txt)
