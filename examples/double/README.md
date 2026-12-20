# Example: double

A Lean definition with a proof (`lean/Double.lean`), a Ruby implementation (`double.rb`), and Minitest tests connecting them (`double_test.rb`).

```sh
(cd lean && lake build)
bundle exec ruby double_test.rb
bundle exec rake lean:check   # Linux only
```
