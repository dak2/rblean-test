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

      private

      def lean_server = Test.server

      def lean_proof_failure(source)
        axioms = lean_server.declaration_axioms(source)
      rescue SourceError => e
        "Lean reported errors:\n#{e.message}"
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
