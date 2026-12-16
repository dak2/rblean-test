# frozen_string_literal: true

require_relative "lib/rblean/test/version"

Gem::Specification.new do |spec|
  spec.name = "rblean-test"
  spec.version = RbLean::Test::VERSION
  spec.authors = ["dak2"]
  spec.summary = "Prove Ruby code against Lean properties in tests"
  spec.homepage = "https://github.com/dak2/rblean-test"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 4.0"

  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir["lib/**/*.rb", "RbLean.lean", "RbLean/**/*.lean", "lakefile.toml", "lean-toolchain", "README.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]

  # Not ">= 0.9": counterexample is only on main until rblean 0.9.0 is released.
  spec.add_dependency "rblean"
end
