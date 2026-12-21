# Changelog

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
