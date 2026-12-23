# frozen_string_literal: true

module RbLean
  module Test
    module Assertions
      # Not any axiom: sorryAx or a user's own axiom leaves the proof incomplete.
      STANDARD_AXIOMS = %w[propext Classical.choice Quot.sound].freeze
      STATEMENT_CHECK = "rblean_test_statement"
      private_constant :STATEMENT_CHECK

      def assert_proves(source, msg = nil)
        failure = lean_proof_failure(source)
        assert failure.nil?, message(msg, "") { failure }
      end

      def refute_proves(source, msg = nil)
        refute lean_proof_failure(source).nil?, message(msg, "") { "Expected Lean not to prove:\n#{source}" }
      end

      def assert_theorem(name, source = "", msg = nil, statement: nil)
        failure = lean_theorem_failure(name, source, statement)
        assert failure.nil?, message(msg, "") { failure }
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
          code = lines[m.line - 1]&.strip
          # Not after Lean's text: indented goals and the code line read as one block.
          code.nil? || code.empty? ? "#{m.line}:#{m.column}: #{m.text}" : "#{m.line}:#{m.column}: #{code}\n#{m.text}"
        end.join("\n\n")
      end

      def lean_theorem_failure(name, source, statement)
        extra = lean_server.axioms(name, source) - STANDARD_AXIOMS
        return "#{name} depends on axioms beyond #{STANDARD_AXIOMS.join(", ")}: #{extra.join(", ")}" unless extra.empty?

        lean_statement_failure(name, source, statement)
      rescue TermError, SourceError => e
        "Lean could not find #{name}:\n#{e.message}"
      end

      # Not a comparison of texts: Lean accepts the same statement written another way.
      def lean_statement_failure(name, source, statement)
        # Not autoImplicit: Lean would bind a misspelled name instead of reporting it.
        check = "set_option autoImplicit false in theorem _root_.#{STATEMENT_CHECK} : (#{statement || "type_of% @#{name}"}\n) := @#{name}"
        axioms = lean_server.declaration_axioms("#{source}\n#{check}").fetch(STATEMENT_CHECK)
      rescue SourceError => e
        in_source = e.errors.any? { |m| m.line <= source.count("\n") + 1 }
        return "Lean reported errors:\n#{lean_error_text(e, source)}" if in_source

        problem = statement ? "does not prove #{statement}" : "is not a theorem"
        "#{name} #{problem}:\n#{e.errors.map(&:text).join("\n\n")}"
      else
        "The statement of #{name} uses sorry or an axiom: #{statement}" unless (axioms - STANDARD_AXIOMS).empty?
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
