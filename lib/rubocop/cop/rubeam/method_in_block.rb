# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # A program's classes are compiled with all their methods, so on RuBEAM a `def`
      # stands in a class or a module. In a block it does only in `Class.new`,
      # `Module.new`, `Struct.new` or `Data.define` that goes straight into a constant, and in
      # a concern's `included` and `class_methods` and an association's block. A single object can't have a method.
      #
      # @example
      #   # bad
      #   Post.class_eval do
      #     def summary = body.first(100)
      #   end
      #
      #   def client.name = "test"
      #
      #   # good
      #   class Post
      #     def summary = body.first(100)
      #   end
      class MethodInBlock < Base
        MSG_BLOCK = "RuBEAM doesn't compile a `def` in this block. Write it in the class's or the module's own body."
        MSG_NESTED = "RuBEAM doesn't compile a `def` inside another. Write it beside it."
        MSG_OBJECT = "RuBEAM doesn't have methods of a single object. Define it in a class."
        MSG_OUTSIDE = "RuBEAM doesn't compile `def %<class>s.%<name>s` outside the class. Write `def self.%<name>s` in it."
        MAKERS = %w[Class.new Module.new Struct.new Data.define].freeze
        # (`refine` is UnsupportedMethod's to say)
        MACROS = %i[included class_methods prepended has_many refine].freeze

        def on_def(node)
          around = node.each_ancestor(:any_block, :any_def, :class, :module, :sclass).first
          if around&.any_def_type? then add_offense(node.loc.keyword.join(node.loc.name), message: MSG_NESTED)
          elsif around&.any_block_type? && !compiled?(around) then add_offense(node.loc.keyword.join(node.loc.name), message: MSG_BLOCK)
          end
        end

        def on_defs(node)
          return on_def(node) if node.receiver.self_type?

          if node.receiver.const_type?
            around = node.each_ancestor(:class, :module).first
            # (`def Foo.x` in Foo itself is fine)
            return if around && around.identifier.source == node.receiver.source

            add_offense(node.loc.keyword.join(node.loc.name), message: format(MSG_OUTSIDE, class: node.receiver.source, name: node.method_name))
          else
            add_offense(node.loc.keyword.join(node.loc.name), message: MSG_OBJECT)
          end
        end

        def on_sclass(node)
          add_offense(node.loc.keyword.join(node.identifier.source_range), message: MSG_OBJECT) unless node.identifier.self_type?
        end

        private

        def compiled?(block)
          call = block.send_node
          return MACROS.include?(call.method_name) if call.receiver.nil?

          MAKERS.include?("#{call.receiver.source.delete_prefix("::")}.#{call.method_name}") && block.parent&.casgn_type?
        end
      end
    end
  end
end
