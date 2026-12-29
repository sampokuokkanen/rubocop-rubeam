# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # An Array in a constant is part of the code where it's read on RuBEAM, so
      # adding to it from a method raises. (Storing a key in a Hash, or adding to a Set,
      # works, but each write makes the VM look through every process: not in a request.)
      #
      # @example
      #   # bad
      #   HANDLERS = []
      #   def self.register(handler) = HANDLERS << handler
      #
      #   # good
      #   class << self
      #     def handlers = @handlers ||= []
      #     def register(handler)
      #       @handlers = handlers + [handler]
      #     end
      #   end
      class ConstantInPlace < Base
        include Values

        MSG = "Changing the Array `%<name>s` from a method raises on RuBEAM. Keep it in a class's instance variable, and assign a new one."

        def on_new_investigation
          arrays = processed_source.ast&.each_node(:casgn)&.select { |n| n.children[2]&.array_type? }&.to_set { |n| n.children[1] }
          return if arrays.nil? || arrays.empty?

          processed_source.ast.each_node(:any_def) do |method|
            method.body&.each_node(:send, :op_asgn, :or_asgn) do |n|
              what = changed(n)
              next unless what&.const_type? && arrays.include?(what.short_name) && n.each_ancestor(:any_def).first.equal?(method)

              add_offense(n, message: format(MSG, name: what.source))
            end
          end
        end
      end
    end
  end
end
