# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # RuBEAM makes classes when it compiles, not while the program runs: `Class.new`,
      # `Module.new`, `Struct.new` and `Data.define` go straight into a constant (or after `class X <`).
      #
      # @example
      #   # bad
      #   row = Struct.new(:name, :price)
      #   rows.map { |r| row.new(*r) }
      #
      #   # good
      #   Row = Struct.new(:name, :price)
      class ClassAtRunTime < Base
        MSG = "RuBEAM can't make a class while the program runs. Assign `%<what>s` to a constant."
        MAKERS = { Class: :new, Module: :new, Struct: :new, Data: :define }.freeze
        RESTRICT_ON_SEND = MAKERS.values.uniq.freeze

        def on_send(node)
          to = node.receiver
          return unless to&.const_type? && (to.namespace.nil? || to.namespace.cbase_type?) && MAKERS[to.short_name] == node.method_name
          return if to.short_name == :Data && node.method?(:new)

          whole = node.block_node || node
          parent = whole.parent
          return if parent&.casgn_type? || (parent&.class_type? && parent.parent_class.equal?(whole))
          return if to.short_name == :Class && made_and_used?(whole)

          add_offense(node, message: format(MSG, what: "#{to.source}.#{node.method_name}"))
        end

        private

        # Class.new(Base).new(…), Class.new.include(Helper).new: known when compiling
        def made_and_used?(node)
          call = node.parent
          return false unless call&.send_type? && call.receiver.equal?(node)

          call.method?(:new) ? (node.method?(:include) || node.arguments.one?) : call.method?(:include) && made_and_used?(call)
        end
      end
    end
  end
end
