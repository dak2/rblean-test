# rblean-test

Prove Ruby code against Lean properties in tests. Built on [RbLean](https://github.com/dak2/rblean).

Work in progress. So far it holds `RbLean.Ruby`, a Lean model of Ruby's values that proofs about Ruby code rely on:

- `RbLean.Ruby.Hash`: Ruby's `Hash`, with each key once by type. `[]`, `key?`, `keys`, `size`, `[]=`, `to_h`, `merge` with and without a block, and `==`.

The model is checked against CRuby on generated inputs (`test/hash_model_test.rb`).

## Development

```
lake build
bundle exec rake test
```

## License

MIT
