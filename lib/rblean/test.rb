# frozen_string_literal: true

require "rblean"
require "rblean/theorem"
require "minitest"
require_relative "test/version"
require_relative "test/assertions"

module RbLean
  module Test
    @lock = Mutex.new
    @server = nil
    @project = nil
    @timeout = 60
    @scratch = 1

    class << self
      attr_reader :project, :timeout, :scratch

      def project=(path)
        configure(:project, path)
      end

      def timeout=(seconds)
        configure(:timeout, seconds)
      end

      def scratch=(count)
        configure(:scratch, count)
      end

      def server
        @lock.synchronize do
          @server ||= RbLean.start(project: @project, timeout: @timeout, scratch: @scratch).tap do |s|
            # Not at_exit: minitest/autorun runs the tests in its own at_exit, which may come after ours.
            Minitest.after_run { s.close }
          end
        end
      end

      private

      def configure(name, value)
        @lock.synchronize do
          raise Error, "set RbLean::Test.#{name} before the first assertion" if @server

          instance_variable_set(:"@#{name}", value)
        end
      end
    end
  end
end
