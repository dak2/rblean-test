# Changelog

## [0.8.0](https://github.com/dak2/rblean-test/compare/v0.7.0...v0.8.0) (2027-01-02)


### Features

* fail when the conditions of a Ruby theorem contradict each other ([#40](https://github.com/dak2/rblean-test/issues/40)) ([7c7cd7f](https://github.com/dak2/rblean-test/commit/7c7cd7f221251d2729f64bba748142f5716ddc9d))
* fail when the hypotheses of a Lean theorem contradict each other ([#43](https://github.com/dak2/rblean-test/issues/43)) ([3ad39d9](https://github.com/dak2/rblean-test/commit/3ad39d9e0f631a880c53900d884fb08fb197effa))


### Bug Fixes

* accept a Ruby theorem that concludes false on purpose ([#42](https://github.com/dak2/rblean-test/issues/42)) ([dcee8be](https://github.com/dak2/rblean-test/commit/dcee8be9a962e1a22cd45db88ce0f16223d91084))

## [0.7.0](https://github.com/dak2/rblean-test/compare/v0.6.0...v0.7.0) (2026-12-30)


### Features

* add assert_matches_lean ([#38](https://github.com/dak2/rblean-test/issues/38)) ([ae4a401](https://github.com/dak2/rblean-test/commit/ae4a401f009f5f964454b1216605eb51d4d29830))
* prove Ruby theorems with lemmas and say why one is not proved ([#39](https://github.com/dak2/rblean-test/issues/39)) ([7ec94f6](https://github.com/dak2/rblean-test/commit/7ec94f67de7d55792efd201418ee0cd812f8136b))


### Bug Fixes

* reject unknown names in a Ruby theorem ([#33](https://github.com/dak2/rblean-test/issues/33)) ([e2d312c](https://github.com/dak2/rblean-test/commit/e2d312ced19ec9a4fd276c209216e57896c5946d))


### Performance Improvements

* check a theorem in one Lean request ([#36](https://github.com/dak2/rblean-test/issues/36)) ([05bc2e9](https://github.com/dak2/rblean-test/commit/05bc2e950a60f4e1cbcaec3a98a8e95485515979))

## [0.6.0](https://github.com/dak2/rblean-test/compare/v0.5.0...v0.6.0) (2026-12-26)


### Features

* prove theorems written in Ruby with assert_proves ([#31](https://github.com/dak2/rblean-test/issues/31)) ([b394128](https://github.com/dak2/rblean-test/commit/b39412853c850fb1a7d57052f77f51bde37777dd))

## [0.5.0](https://github.com/dak2/rblean-test/compare/v0.4.0...v0.5.0) (2026-12-25)


### ⚠ BREAKING CHANGES

* assert_proves fails on a source without a theorem or an example of a proposition.
* refute_proves is removed. Prove the negation with assert_proves instead, such as `theorem t : ¬ (1 = 2) := by decide`.

### Features

* check what a theorem states in assert_theorem ([#27](https://github.com/dak2/rblean-test/issues/27)) ([24440fe](https://github.com/dak2/rblean-test/commit/24440fe7f835ef0535a531efe14919c8d31d5da3))
* fail assert_proves when the source proves nothing ([#30](https://github.com/dak2/rblean-test/issues/30)) ([21d878f](https://github.com/dak2/rblean-test/commit/21d878fed48359b0c9c2917345da9258c8ce2a32))
* remove refute_proves ([#29](https://github.com/dak2/rblean-test/issues/29)) ([669d0d5](https://github.com/dak2/rblean-test/commit/669d0d59c28f3bf62abf24de5203685bd8d5141e))

## [0.4.0](https://github.com/dak2/rblean-test/compare/v0.3.0...v0.4.0) (2026-12-23)


### ⚠ BREAKING CHANGES

* assert_holds is removed. Call RbLean::Test.server.counterexample instead.

### Features

* remove assert_holds ([#24](https://github.com/dak2/rblean-test/issues/24)) ([569eb22](https://github.com/dak2/rblean-test/commit/569eb229ec1364dba9232754d1f32e77bfd58597))
* require RbLean 0.11 for assert_holds preconditions ([#23](https://github.com/dak2/rblean-test/issues/23)) ([de60835](https://github.com/dak2/rblean-test/commit/de60835daaf8b5577c6811e8bbe19a504e4798fc))
* seed assert_holds inputs from Minitest's seed ([#21](https://github.com/dak2/rblean-test/issues/21)) ([becc860](https://github.com/dak2/rblean-test/commit/becc860714c18ad1fac9abc2307fb5b3362f4951))
* show the source line before Lean's error text ([#25](https://github.com/dak2/rblean-test/issues/25)) ([36ffc4a](https://github.com/dak2/rblean-test/commit/36ffc4a5472372a79e464ddb85f7ec68c7e0f697))

## [0.3.0](https://github.com/dak2/rblean-test/compare/v0.2.0...v0.3.0) (2026-12-20)


### Features

* add assert_theorem ([#16](https://github.com/dak2/rblean-test/issues/16)) ([3934e64](https://github.com/dak2/rblean-test/commit/3934e649af8c914808f6f49be37fff51a71cd774))
* add RbLean::Test.scratch for parallel tests ([#19](https://github.com/dak2/rblean-test/issues/19)) ([37af3f8](https://github.com/dak2/rblean-test/commit/37af3f85d9c31b41ae3dce93aca5db2e25ffa786))
* show the failing Lean line in failure messages ([#17](https://github.com/dak2/rblean-test/issues/17)) ([2813019](https://github.com/dak2/rblean-test/commit/2813019f7d47c46075dc55e46c81180011a567c2))

## [0.2.0](https://github.com/dak2/rblean-test/compare/v0.1.0...v0.2.0) (2026-12-20)


### ⚠ BREAKING CHANGES

* assert_holds takes msg as its third positional argument.

### Features

* add assert_lean_equal ([#8](https://github.com/dak2/rblean-test/issues/8)) ([b79a675](https://github.com/dak2/rblean-test/commit/b79a675bea99508f40b03d698471646b87af4ecf))
* add rake lean:check ([#11](https://github.com/dak2/rblean-test/issues/11)) ([fe7efb8](https://github.com/dak2/rblean-test/commit/fe7efb8ac8986cdd99272cbf9c3848759088be2e))
* add RbLean::Test.timeout ([#13](https://github.com/dak2/rblean-test/issues/13)) ([ff48f6b](https://github.com/dak2/rblean-test/commit/ff48f6b0295387d92c95f5a2150623550d6fb69b))


### Bug Fixes

* make assert_holds fail on Lean errors and take msg like the others ([#12](https://github.com/dak2/rblean-test/issues/12)) ([ea888dc](https://github.com/dak2/rblean-test/commit/ea888dc33dd695ac37548eb9ebfe0c8529d15aba))

## 0.1.0 (2026-12-20)


### Features

* add assert_holds ([a8c822a](https://github.com/dak2/rblean-test/commit/a8c822ad4a21a046e2bb295986c86df05bbd30cb))
* add assert_holds ([3fc5be2](https://github.com/dak2/rblean-test/commit/3fc5be2da9086662542cbb594a9631243762682a))
* add assert_proves and refute_proves ([a0c137f](https://github.com/dak2/rblean-test/commit/a0c137f0d10b1111b051fa54c48a67da12b70cd1))
* add assert_proves and refute_proves ([d8b6af0](https://github.com/dak2/rblean-test/commit/d8b6af095114dbc4caa91e5fac3013e9dbc37e01))
