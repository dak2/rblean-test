# frozen_string_literal: true

require "rblean"
require "minitest"
require_relative "test/version"
require_relative "test/assertions"

module RbLean
  module Test
    @lock = Mutex.new
    @server = nil
    @project = nil

    class << self
      attr_reader :project

      def project=(path)
        @lock.synchronize do
          raise Error, "set RbLean::Test.project before the first assertion" if @server

          @project = path
        end
      end

      def server
        @lock.synchronize do
          @server ||= RbLean.start(project: @project).tap do |s|
            # Not at_exit: minitest/autorun runs the tests in its own at_exit, which may come after ours.
            Minitest.after_run { s.close }
          end
        end
      end
    end
  end
end
