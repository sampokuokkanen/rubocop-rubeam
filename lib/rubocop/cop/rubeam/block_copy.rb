# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # A block's parameter is a copy on RuBEAM: what the block changes in it in place
      # isn't in the collection afterwards. **No error is raised there.**
      #
      # Reported when the block does nothing else with the changed copy, and the
      # collection is still there afterwards (a variable that's read again, an ivar, or what a method was given).
      #
      # @safety
      #   The correction is unsafe: a relation has no `map!`, and `map!` puts the
      #   elements back, which a frozen array refuses.
      #
      # @example
      #   # bad
      #   rows.each { |row| row[:total] = row[:price] * row[:count] }
      #   names.each { |name| name << "!" }
      #   groups.each { |key, list| list.sort! }
      #
      #   # good
      #   rows.map! { |row| row[:total] = row[:price] * row[:count]; row }
      #   names.map! { |name| name + "!" }
      #   groups.each { |key, list| groups[key].sort! }
      class BlockCopy < Base
        include Values
        extend AutoCorrector

        MSG = "The block changes its own copy of `%<name>s` on RuBEAM: %<from>s stays as it was. " \
              "Use `map!`, or change it by its index or key."
        EACH = %i[each each_with_index each_pair each_value reverse_each].to_set.freeze

        def on_block(node)
          call = node.send_node
          return unless EACH.include?(call.method_name) && (from = kept_collection(call.receiver, node))

          check(node, names(node), from) { |corrector, change| fix(corrector, node, change) }
        end
        alias on_numblock on_block
        alias on_itblock on_block

        def on_for(node)
          return unless node.variable.lvasgn_type? && (from = kept_collection(node.collection, node))

          check(node, [node.variable.children.first], from)
        end

        private

        def check(node, names, from, &correct)
          return unless node.body

          all = changes(node.body)
          all.each do |change, var, _|
            name = var.children.first
            next unless var.lvar_type? && names.include?(name) && !assigned?(node.body, name)
            next if used_otherwise?(node.body, name, all.map { |_, v, _| v }, change)

            add_offense(change, message: format(MSG, name:, from: "`#{from.source}`")) do |corrector|
              correct&.call(corrector, change) if all.count { |_, v, _| names.include?(v.children.first) } == 1
            end
          end
        end

        # What the block's parameters are elements of, if the program still has it after the block
        def kept_collection(node, block)
          node = node.receiver while node&.call_type? && node.receiver && SAME_ELEMENTS.include?(node.method_name) && !node.arguments?
          node = node.children.first.receiver if node&.any_block_type? && SAME_ELEMENTS.include?(node.method_name)
          var = root(node)
          return unless var && VARIABLES.include?(var.type)
          return node unless var.lvar_type?

          scope = block.each_ancestor(:any_def).first || block.each_ancestor.to_a.last
          return unless scope && !made_of_shared_objects?(var, scope)
          # what a method or an outer block was given is somebody else's too
          return node if given?(var, block)

          later = scope.each_node(:lvar).any? do |n|
            n.children.first == var.children.first && !inside?(n, block) && (after?(n, block) || in_loop_together?(n, block, scope))
          end
          node if later
        end

        def given?(var, block)
          name = var.children.first
          method = block.each_ancestor(:any_def).first
          outer_block_parameter?(var, block) || (method && method.arguments.each_descendant(:arg, :kwarg).any? { |a| a.children.first == name })
        end

        def outer_block_parameter?(var, block) = block.each_ancestor(:block).any? { |b| names(b).include?(var.children.first) }

        # `links = doc.css("a")`, `posts = Post.where(…)`: nodes and records are shared, also on RuBEAM
        SHARED = %i[css xpath search at_css children where all includes preload eager_load order limit joins find_by to_records records].freeze
        def made_of_shared_objects?(var, scope)
          scope.each_node(:lvasgn).any? do |a|
            a.children.first == var.children.first && a.children[1]&.each_node(:call)&.any? { |c| SHARED.include?(c.method_name) }
          end
        end

        def names(block)
          case block.type
          when :numblock then (1..block.children[1]).map { :"_#{it}" }
          when :itblock then [:it]
          else block.arguments.each_descendant(:arg, :procarg0).filter_map { |a| a.children.first if a.children.first.is_a?(Symbol) }
          end
        end

        def assigned?(body, name) = body.each_node(:lvasgn).any? { |n| n.children.first == name }

        # Read for something else once it's changed: the copy may be all that's wanted (`out << row`)
        def used_otherwise?(body, name, changed, change)
          body.each_node(:lvar).any? do |n|
            n.children.first == name && after?(n, change) && !asked_first?(n, change) && changed.none? { |c| c.equal?(n) }
          end || value_used?(change, body)
        end

        # `row[:x] = 1 if row[:n]`: the condition comes later in the text, and runs before
        def asked_first?(node, change)
          change.each_ancestor(:if, :while, :until).any? { |i| i.condition.equal?(node) || node.each_ancestor.any? { |a| a.equal?(i.condition) } }
        end

        # `[row[:x] = 1, …]`: what's changed goes on somewhere
        def value_used?(change, body)
          change.send_type? && !change.method?(:[]=) && !change.equal?(body) && change.parent.type?(:send, :lvasgn, :ivasgn, :array, :hash, :pair, :return)
        end

        def inside?(node, block) = node.each_ancestor.any? { |a| a.equal?(block) }

        def fix(corrector, block, change)
          call = block.send_node
          args = names(block)
          return unless block.block_type? && block.arguments.children.all? { |a| a.type?(:arg, :procarg0) }
          return if block.each_node(:next, :break, :redo, :return).any?

          if args.size == 2 && %i[each each_pair].include?(call.method_name) && call.receiver.variable?
            # a Hash: the value goes by its key
            key, value = args
            var = root(changed(change))
            corrector.replace(var, "#{call.receiver.source}[#{key}]") if var.children.first == value
          elsif args.size == 1 && %i[each each_value].include?(call.method_name) && !of_another_collection?(call.receiver, block) && unused_value?(block)
            corrector.replace(call.loc.selector, call.method?(:each) ? "map!" : "transform_values!")
            corrector.insert_after(block.body, block.single_line? ? "; #{args.first}" : "\n#{" " * block.body.source_range.column}#{args.first}")
          end
        end

        # `rows.select { … }`, or a list that an outer block was given: it's `rows` that would have to change
        def of_another_collection?(node, block)
          return true if node.any_block_type? || (node.call_type? && !ELEMENT.include?(node.method_name))

          var = root(node)
          var.lvar_type? && outer_block_parameter?(var, block)
        end
      end
    end
  end
end
