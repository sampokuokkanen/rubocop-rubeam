# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # A program's classes are compiled with all their methods, so on RuBEAM a `def`
      # stands in a class or a module. In a block it does only in `Class.new`,
      # `Module.new`, `Struct.new` or `Data.define` that goes straight into a constant, and in
      # a concern's `included` and `class_methods` and an association's block, and in `X.class_eval` of a
      # constant, in a class's body or at the top level. A single object can't have a method.
      #
      # @example
      #   # bad
      #   def add_summary(model)
      #     model.class_eval { def summary = body.first(100) }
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
        EVALS = %i[class_eval module_eval instance_eval class_exec module_exec].freeze
        # (`refine` and `extending` are UnsupportedMethod's to say)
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
          return true if opens?(block, call) || call.method?(:extending)
          return MACROS.include?(call.method_name) if call.receiver.nil?

          MAKERS.include?("#{call.receiver.source.delete_prefix("::")}.#{call.method_name}") && block.parent&.casgn_type?
        end

        # `Post.class_eval { … }` as a statement of a class's body or of the file: compiled as `class Post`
        def opens?(block, call)
          return false unless EVALS.include?(call.method_name) && (call.receiver.nil? || call.receiver.const_type?)
          return false if block.arguments? || call.arguments?

          around = block.parent
          around = around.parent if around&.begin_type?
          around.nil? || around.type?(:class, :module)
        end
      end
    end
  end
end
