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

A failure ends with the generated Lean. The proof is `grind`; give other tactics with `by`. To use your own Lean definitions, pass their source, or an `import`, after the name.

The block looks like Ruby but means what Lean means, so some arithmetic differs:

| Expression | Ruby | Lean |
| --- | --- | --- |
| `3 - 5` on `Nat` | `-2` | `0`; use `Int` for values that may be negative |
| `x / 0`, `x % 0` | `ZeroDivisionError` | `0`, `x` |
| `-7 / -2`, `-7 % -2` on `Int` | `3`, `-1` | `4`, `1`: the remainder is never negative |

### Check a proof in a Lean file

Keep proofs in the Lake project's `.lean` files and check them by name. `assert_theorem` passes when the theorem proves `statement` and depends only on the three standard axioms.

```ruby
RbLean::Test.project = "lean"

def test_double_even
  assert_theorem("double_even", "import Double", statement: "∀ n, double n % 2 = 0")
end
```

Without `statement`, a theorem changed to prove something weaker still passes.

### Compare a Lean value

`assert_lean_equal` evaluates a Lean term, after an optional source, and compares its value with `assert_equal`. Values come back through `Lean.ToJson`, mapped as in [RbLean's `eval`](https://github.com/dak2/rblean#evaluate-a-lean-term).

```ruby
assert_lean_equal(6, "Nat.gcd 12 18")
```

When Lean cannot evaluate the term, the assertion fails with Lean's error.

### Server

All assertions share one Lean server, started by the first one and stopped after the tests. `RbLean::Test.server` returns it, for RbLean calls without an assertion, such as [`bind`](https://github.com/dak2/rblean#call-lean-functions-from-ruby) to check chosen values:

```ruby
def test_double
  lean_double = RbLean::Test.server.bind("double", "import Double")
  [0, 1, 2**64].each { |n| assert_equal lean_double.(n), double(n) }
end
```

### Use a Lake project

Set `RbLean::Test.project` before the first assertion to import the project's modules. Run `lake build` there first.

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
