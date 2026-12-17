# frozen_string_literal: true

require "rblean"
require_relative "test/version"

module RbLean
  # Proves Ruby code against Lean properties in tests.
  module Test
    # The Lake package holding the Lean model of Ruby, RbLean.Ruby.
    ROOT = File.expand_path("../..", __dir__)
  end
end
