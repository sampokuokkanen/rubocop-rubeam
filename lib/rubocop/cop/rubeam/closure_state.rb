# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # A lambda, a proc, a thread's block and `define_method`'s hold copies of the
      # variables around them on RuBEAM, and changing one raises. (A block given to `each`,
      # `map` or another call can: it's the ones that are kept and run later.)
      #
      # @example
      #   # bad
      #   count = 0
      #   add = ->(n) { count += n }
      #   seen = []
      #   threads = urls.map { |url| Thread.new { seen << fetch(url) } }
      #
      #   # good: have it return a value
      #   count = numbers.sum
      #   seen = urls.map { |url| Thread.new { fetch(url) } }.map(&:value)
      class ClosureState < Base
        include Values

        MSG = "%<block>s has a copy of `%<name>s` on RuBEAM, and raises when it changes it. Have it return a value instead."
        CLASSES = %w[Thread Proc].freeze

        def on_block(node)
          return unless node.body && (kind = kept(node))

          assignments = node.body.each_node(:lvasgn).map { |n| [n, n.children.first] }
          mutations = changes(node.body).filter_map { |n, var, _| [n, var.children.first] if var.lvar_type? }
          (assignments + mutations).uniq { |n, _| n.source_range.begin_pos }.each do |n, name|
            next unless outside?(name, node) && n.each_ancestor(:block, :numblock, :itblock).find { |b| kept(b) }.equal?(node)

            n = n.parent if n.parent.type?(:op_asgn, :or_asgn, :and_asgn) && n.parent.children.first.equal?(n)
            add_offense(n, message: format(MSG, block: kind, name:))
          end
        end
        alias on_numblock on_block
        alias on_itblock on_block

        private

        def kept(node)
          call = node.send_node
          return "This lambda" if node.lambda?
          return "This proc" if call.method?(:proc) && call.receiver.nil?
          return "`define_method`'s block" if call.method?(:define_method)

          "`#{call.receiver.source}.#{call.method_name}`'s block" if %i[new start fork].include?(call.method_name) && call.receiver&.const_type? && CLASSES.include?(call.receiver.source.delete_prefix("::"))
        end

        # a local variable of the code around the block, not one of its own or of a block in it
        def outside?(name, block)
          return false if parameters(block).include?(name)

          inner = block.body.each_node(:block).any? { |b| parameters(b).include?(name) }
          return false if inner

          block.each_ancestor.any? do |a|
            # (`define_method` in a class's body)
            break a.body ? assigned_before?(a.body, name, block) : false if a.type?(:class, :module, :sclass)
            return true if a.any_block_type? && parameters(a).include?(name)

            if a.any_def_type?
              return a.arguments.each_descendant.any? { |p| p.children.first == name } || assigned_before?(a.body, name, block)
            end
            a.parent.nil? && assigned_before?(a, name, block)
          end
        end

        # by code whose variables the block sees: not in another block beside it
        def assigned_before?(body, name, block)
          around = block.each_ancestor(:any_block, :any_def, :class, :module, :sclass).to_a
          body.each_node(:lvasgn).any? do |n|
            n.children.first == name && n.source_range.begin_pos < block.source_range.begin_pos &&
              n.each_ancestor(:any_block, :any_def, :class, :module, :sclass).all? { |a| around.any? { |b| b.equal?(a) } }
          end
        end

        def parameters(block)
          return [] unless block.block_type?

          block.arguments.each_descendant(:arg, :optarg, :kwarg, :kwoptarg, :restarg, :procarg0, :shadowarg).map { |a| a.children.first }
        end
      end
    end
  end
end
