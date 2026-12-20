# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "rblean/test"
require "minitest/autorun"

module TestHelper
  def lean_available?
    RbLean.toolchain
    true
  rescue RbLean::ToolchainNotFound
    false
  end
end
