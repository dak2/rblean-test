# frozen_string_literal: true

module RbLean
  module Test
    module Assertions
      # Not any axiom: sorryAx or a user's own axiom leaves the proof incomplete.
      STANDARD_AXIOMS = %w[propext Classical.choice Quot.sound].freeze

      def assert_proves(source, msg = nil)
        failure = lean_proof_failure(source)
        assert failure.nil?, message(msg, "") { failure }
      end

      def refute_proves(source, msg = nil)
        refute lean_proof_failure(source).nil?, message(msg, "") { "Expected Lean not to prove:\n#{source}" }
      end

      def assert_theorem(name, source = "", msg = nil)
        axioms = lean_server.axioms(name, source)
      rescue TermError, SourceError => e
        flunk message(msg, "") { "Lean could not find #{name}:\n#{e.message}" }
      else
        extra = axioms - STANDARD_AXIOMS
        assert extra.empty?, message(msg, "") { "#{name} depends on axioms beyond #{STANDARD_AXIOMS.join(", ")}: #{extra.join(", ")}" }
      end

      def assert_holds(property, source, msg = nil, count: 100, &)
        # Not Random.new: --seed would not reproduce the generated inputs.
        random = Minitest.seed ? Random.new(Minitest.seed) : Random.new
        found = lean_server.counterexample(property, source, count:, random:, &)
      rescue TermError, SourceError => e
        flunk message(msg, "") { "Lean could not check #{property}:\n#{lean_error_text(e, source)}" }
      else
        inputs, result = found
        assert found.nil?, message(msg, "") { "#{property} fails for inputs #{mu_pp(inputs)}: the block returned #{mu_pp(result)}" }
      end

      def assert_lean_equal(expected, term, source = "", msg = nil)
        actual = lean_server.eval(term, source)
      rescue TermError, SourceError => e
        flunk message(msg, "") { "Lean could not evaluate #{term}:\n#{lean_error_text(e, source)}" }
      else
        assert_equal expected, actual, msg
      end

      private

      def lean_server = Test.server

      # Not Lean's line number alone: a heredoc in a test has no visible line numbers.
      def lean_error_text(error, source)
        return error.message unless error.is_a?(SourceError)

        lines = source.lines
        error.errors.map do |m|
          code = lines[m.line - 1]&.chomp
          ["#{m.line}:#{m.column}: #{m.text}", *("  #{code}" if code && !code.strip.empty?)].join("\n")
        end.join("\n")
      end

      def lean_proof_failure(source)
        axioms = lean_server.declaration_axioms(source)
      rescue SourceError => e
        "Lean reported errors:\n#{lean_error_text(e, source)}"
      else
        extra = axioms.filter_map do |name, list|
          rest = list - STANDARD_AXIOMS
          "#{name}: #{rest.join(", ")}" unless rest.empty?
        end
        "Proofs depend on axioms beyond #{STANDARD_AXIOMS.join(", ")}:\n#{extra.join("\n")}" unless extra.empty?
      end
    end
  end
end
