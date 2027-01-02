# frozen_string_literal: true

require_relative "lib/rblean/test/version"

Gem::Specification.new do |spec|
  spec.name = "rblean-test"
  spec.version = RbLean::Test::VERSION
  spec.authors = ["dak2"]
  spec.summary = "Prove Lean theorems in Ruby tests"
  spec.homepage = "https://github.com/dak2/rblean-test"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 4.0"

  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir["lib/**/*.rb", "README.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]

  spec.add_dependency "minitest", ">= 5.25"
  spec.add_dependency "rblean", "~> 0.16", ">= 0.16.2"
end
