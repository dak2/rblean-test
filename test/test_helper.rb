# frozen_string_literal: true

# Not after minitest/autorun: rblean closes its servers at exit, which must come after the tests run.
require "rblean/test"
require "minitest/autorun"

# One Lean server for the whole run: starting one and importing RbLean takes seconds.
LEAN = RbLean.start(project: RbLean::Test::ROOT)
