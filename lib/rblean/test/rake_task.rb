# frozen_string_literal: true

require "rake"
require "rake/tasklib"
require "rblean"

module RbLean
  module Test
    class RakeTask < Rake::TaskLib
      def initialize(name = "lean:check", project: ".", paranoid: false)
        super()
        desc "Re-check every proof in the Lake project with the kernel"
        task(name) do
          report = RbLean.check(project:, paranoid:)
          $stdout.print report.output
          raise "lake check failed" unless report.success?
        end
      end
    end
  end
end
