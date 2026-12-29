# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # `yield(config)` gives the block what the method `config` returns, a copy on
      # RuBEAM: what the block sets in it is lost, **without an error**. An instance variable
      # that's yielded keeps the changes, on a class.
      #
      # @example
      #   # bad
      #   def self.config = @config ||= Config.new
      #   def self.configure = yield(config)
      #
      #   # good
      #   def self.configure
      #     @config ||= Config.new
      #     yield(@config)
      #   end
      class YieldedObject < Base
        MSG = "The block changes a copy of what `%<what>s` gives on RuBEAM. Yield the instance variable that keeps it."
        MSG_CONST = "The block changes a copy of `%<what>s` on RuBEAM. Keep the object in an instance variable, and yield that."
        CONFIGURES = /\A(?:configure|configuration|config|setup|settings?)\z/

        def on_yield(node)
          check(node, node.first_argument) if node.children.one?
        end

        # block.call(config)
        def on_send(node)
          block = node.each_ancestor(:any_def).first&.arguments&.each_child_node(:blockarg)&.first
          return unless block && node.method?(:call) && node.arguments.one? && node.receiver&.lvar_type? && node.receiver.children.first == block.name

          check(node, node.first_argument)
        end

        private

        def check(node, what)
          method = node.each_ancestor(:any_def).first
          return unless method&.method_name&.match?(CONFIGURES)

          if what.const_type?
            add_offense(node, message: format(MSG_CONST, what: what.source))
          elsif what.send_type? && !what.arguments? && (what.receiver.nil? || what.receiver.self_type?)
            add_offense(node, message: format(MSG, what: what.source))
          end
        end
      end
    end
  end
end
