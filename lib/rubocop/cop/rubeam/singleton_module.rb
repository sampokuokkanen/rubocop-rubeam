# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # A variable that's given a Singleton's `instance` has a copy of it on RuBEAM: what's changed
      # through the variable isn't in the instance. **No error is raised.** (A class whose
      # `initialize` makes a `Mutex` or a `Monitor` has one instance for the whole program, in variables too.)
      #
      # @example
      #   # bad
      #   settings = Settings.instance
      #   settings.theme = "dark"
      #
      #   # good
      #   Settings.instance.theme = "dark"
      class SingletonModule < Base
        include Values

        MSG = "`%<name>s` is a copy of `%<from>s` on RuBEAM, which this doesn't change. Write `%<from>s.…`, or make a `Mutex` in its `initialize`."

        def on_lvasgn(node)
          name, value = *node
          return unless value&.send_type? && value.method?(:instance) && value.receiver&.const_type? && !value.arguments?

          scope = node.each_ancestor(:any_def).first || processed_source.ast
          writes = scope.each_node(:lvasgn).select { |n| n.children.first == name }
          scope.each_node(:send, :op_asgn, :or_asgn, :and_asgn) do |n|
            next unless sets?(n, name) && after?(n, node) && writes.none? { |w| after?(w, node) && after?(n, w) }

            add_offense(n, message: format(MSG, name:, from: value.source))
          end
        end

        private

        # `x.a = 1`, `x.a += 1`, `x[:a] = 1`, `x << 1`
        def sets?(node, name)
          on = if node.send_type? then node.receiver if node.assignment_method? || IN_PLACE.include?(node.method_name)
               elsif node.children.first.send_type? then node.children.first.receiver
               end
          on&.lvar_type? && on.children.first == name
        end
      end
    end
  end
end
