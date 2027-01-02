# frozen_string_literal: true

module RbLean
  module Test
    module Assertions
      # Not any axiom: sorryAx or a user's own axiom leaves the proof incomplete.
      STANDARD_AXIOMS = %w[propext Classical.choice Quot.sound].freeze
      THEOREM_CHECK = "rblean_test_theorem"
      STATEMENT_CHECK = "rblean_test_statement"
      private_constant :THEOREM_CHECK, :STATEMENT_CHECK

      def assert_proves(source, msg = nil, lemma: nil, allow_vacuous: false)
        # Not ignored: the lemma would look used.
        raise ArgumentError, "lemma: needs an RbLean.theorem; write the lemma in the Lean text" if lemma && !source.is_a?(Theorem)
        raise ArgumentError, "allow_vacuous: needs Lean text; an RbLean.theorem concludes `false` instead" if allow_vacuous && source.is_a?(Theorem)

        failure = source.is_a?(Theorem) ? ruby_theorem_failure(source, lemma) : lean_proof_failure(source, allow_vacuous)
        assert failure.nil?, message(msg, "") { failure }
      end

      def assert_theorem(name, source = "", msg = nil, statement: nil, allow_vacuous: false)
        failure = lean_theorem_failure(name, source, statement, allow_vacuous)
        assert failure.nil?, message(msg, "") { failure }
      end

      def assert_lean_equal(expected, term, source = "", msg = nil)
        assert_equal expected, lean_value(term, source, msg) { lean_server.eval(term, source) }, msg
      end

      def assert_matches_lean(name, inputs, source = "", msg = nil)
        inputs = inputs.to_a
        flunk message(msg, "") { "No values to compare #{name} on" } if inputs.empty?
        lean = lean_value(name, source, msg) { lean_server.bind(name, source) }
        inputs.each do |input|
          args = input.is_a?(Array) ? input : [input]
          call = "#{name}(#{args.map { mu_pp(it) }.join(", ")})"
          expected = lean_value(call, source, msg) { lean.(*args) }
          actual = yield(*args)
          # Not assert_equal: it rejects nil, the value of Lean's none.
          assert expected == actual, message(msg, "") { "Ruby differs from Lean on #{call}:\n#{diff(expected, actual)}" }
        end
      end

      private

      def lean_server = Test.server

      def lean_value(term, source, msg)
        yield
      rescue TermError, SourceError => e
        flunk message(msg, "") { "Lean could not evaluate #{term}:\n#{lean_error_text(e, source)}" }
      end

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

      # Not Server#axioms: Lean reloads the imports when the kind of call changes, and a broken import reads as a missing theorem.
      def lean_theorem_failure(name, source, statement, allow_vacuous)
        checks = ["#check @#{name}", theorem_check(THEOREM_CHECK, name, "type_of% @#{name}")]
        # Not a comparison of texts: Lean accepts the same statement written another way.
        checks << theorem_check(STATEMENT_CHECK, name, statement) if statement
        declarations = lean_server.declarations([source, *checks].join("\n")).to_h { [it.name, it] }
        extra = declarations.fetch(THEOREM_CHECK).axioms - STANDARD_AXIOMS
        return "#{name} depends on axioms beyond #{STANDARD_AXIOMS.join(", ")}: #{extra.join(", ")}" unless extra.empty?

        unproved = statement ? declarations.fetch(STATEMENT_CHECK).axioms - STANDARD_AXIOMS : []
        return "The statement of #{name} uses sorry or an axiom: #{statement}" unless unproved.empty?

        vacuous_text([name]) if !allow_vacuous && declarations.fetch(THEOREM_CHECK).vacuous?
      rescue SourceError => e
        theorem_error_text(e, name, source, statement)
      end

      def theorem_check(check, name, type)
        # Not autoImplicit: Lean would bind a misspelled name instead of reporting it.
        "set_option autoImplicit false in theorem _root_.#{check} : (#{type}\n) := @#{name}"
      end

      def theorem_error_text(error, name, source, statement)
        name_check = source.count("\n") + 2
        first = error.errors.map(&:line).min
        return "Lean could not find #{name}:\n#{errors_text(error.errors.select { it.line == name_check })}" if first == name_check

        # Each theorem check takes two lines.
        in_theorem, in_statement = error.errors.partition { it.line <= name_check + 2 }
        # Not only errors before the checks: an open comment is reported after them.
        return "Lean reported errors:\n#{lean_error_text(error, source)}" if first < name_check || (in_theorem.empty? && !statement)
        return "#{name} is not a theorem:\n#{errors_text(in_theorem)}" unless in_theorem.empty?

        "#{name} does not prove #{statement}:\n#{errors_text(in_statement)}"
      end

      def errors_text(errors) = errors.map(&:text).join("\n\n")

      def ruby_theorem_failure(theorem, lemma)
        RbLean.with_server(lean_server) do
          theorem.prove!(lemma:)
          nil
        rescue SourceError => e
          "Lean reported errors:\n#{lean_error_text(e, theorem.source)}"
        rescue ProofError => e
          "#{e.message}\n\n#{theorem.to_lean}"
        rescue TermError => e
          "Lean rejected #{theorem.name}:\n#{e.message}\n\n#{theorem.to_lean}"
        end
      end

      # Not left to Lean: it rightly accepts a theorem about no values, but a test of one checks nothing.
      def vacuous_text(names)
        "No values satisfy the hypotheses of #{names.join(", ")}: its proof says nothing. If intended, conclude `False` or pass allow_vacuous: true"
      end

      def lean_proof_failure(source, allow_vacuous)
        declarations = lean_server.declarations(source)
      rescue SourceError => e
        "Lean reported errors:\n#{lean_error_text(e, source)}"
      else
        extra = declarations.filter_map do |d|
          rest = d.axioms - STANDARD_AXIOMS
          "#{d.name}: #{rest.join(", ")}" unless rest.empty?
        end
        return "Proofs depend on axioms beyond #{STANDARD_AXIOMS.join(", ")}:\n#{extra.uniq.join("\n")}" unless extra.empty?
        return "Lean found nothing to prove: the source has no theorem or example of a proposition." if declarations.none?(&:proof?)

        vacuous = declarations.select(&:vacuous?).map(&:name).uniq
        vacuous_text(vacuous) unless allow_vacuous || vacuous.empty?
      end
    end
  end
end
