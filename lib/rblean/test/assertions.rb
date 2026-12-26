# frozen_string_literal: true

module RbLean
  module Test
    module Assertions
      # Not any axiom: sorryAx or a user's own axiom leaves the proof incomplete.
      STANDARD_AXIOMS = %w[propext Classical.choice Quot.sound].freeze
      STATEMENT_CHECK = "rblean_test_statement"
      private_constant :STATEMENT_CHECK

      def assert_proves(source, msg = nil)
        failure = source.is_a?(Theorem) ? ruby_theorem_failure(source) : lean_proof_failure(source)
        assert failure.nil?, message(msg, "") { failure }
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

      # Not Theorem#prove!: it does not show Lean's errors with their lines.
      def ruby_theorem_failure(theorem)
        failure = lean_proof_failure("#{theorem.source}\n#{theorem.to_lean}")
        # Not the error alone: the Lean it points into is generated, so the test does not show it.
        [failure, theorem.to_lean.chomp, counterexample_text(theorem)].compact.join("\n\n") if failure
      end

      def counterexample_text(theorem)
        # Not a random seed: the same failure must read the same on every run.
        values = theorem.counterexample(server: lean_server, random: Random.new(0))
        return unless values

        values.empty? ? "The theorem is false." : "The theorem is false for #{values.map { |name, value| "#{name} = #{value.inspect}" }.join(", ")}."
      rescue Error
        # Not raised: Lean cannot test every theorem, and the proof's own failure matters more.
        nil
      end

      def lean_proof_failure(source)
        declarations = lean_server.declarations(source)
      rescue SourceError => e
        "Lean reported errors:\n#{lean_error_text(e, source)}"
      else
        extra = declarations.filter_map do |d|
          rest = d.axioms - STANDARD_AXIOMS
          "#{d.name}: #{rest.join(", ")}" unless rest.empty?
        end
        return "Proofs depend on axioms beyond #{STANDARD_AXIOMS.join(", ")}:\n#{extra.uniq.join("\n")}" unless extra.empty?

        "Lean found nothing to prove: the source has no theorem or example of a proposition." if declarations.none?(&:proof?)
      end
    end
  end
end
