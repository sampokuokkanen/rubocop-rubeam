# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # On RuBEAM two variables never share an Array, a Hash, a String or a plain
      # object: each has a value of its own. What the cops for that have in common:
      # which calls change their receiver, and which variable holds what's changed.
      #
      # RuboCop knows no types, so the methods here are those of Array, Hash and String
      # that a record or another shared object isn't likely to have (`update` and
      # `delete` without an argument are a record's).
      module Values
        IN_PLACE = %i[
          []= << push append prepend unshift insert concat pop shift clear replace fill store merge! deep_merge!
          delete_if reject! select! filter! keep_if map! collect! compact! flatten! uniq! reverse! rotate! shuffle!
          sort! sort_by! slice! transform_values! transform_keys! symbolize_keys! deep_symbolize_keys!
          stringify_keys! deep_stringify_keys! compare_by_identity
          gsub! sub! upcase! downcase! capitalize! swapcase! strip! lstrip! rstrip! squeeze! squish! chomp! chop!
          tr! tr_s! delete_prefix! delete_suffix! succ! next! unicode_normalize! scrub!
        ].to_set.freeze
        # with an argument only: `record.delete` has none
        IN_PLACE_WITH_ARGUMENT = %i[delete delete_at].to_set.freeze
        # an element of a collection, or the value of a key: in Ruby the same object
        ELEMENT = %i[[] fetch dig first last at].to_set.freeze
        SEARCH = %i[find detect min_by max_by].to_set.freeze
        # collections of the same elements
        SAME_ELEMENTS = %i[
          select filter reject sort sort_by reverse values compact uniq take drop take_while drop_while first last
          values_at flatten each_slice partition group_by to_a
        ].to_set.freeze
        VARIABLES = %i[lvar ivar cvar].freeze
        LOOPS = %i[while until while_post until_post for block numblock itblock].freeze

        private

        # The node of what a node changes in place (`x[:a] << 1`: `x[:a]`), or nil
        def changed(node)
          case node.type
          when :send, :csend
            return unless node.receiver

            m = node.method_name
            node.receiver if IN_PLACE.include?(m) || deletes?(node)
          when :op_asgn, :or_asgn, :and_asgn
            to = node.children.first
            to.receiver if to.send_type? && to.method?(:[])
          end
        end

        # `h.delete(:a)`, not `text.delete("s").to_i`: a String's gives another one
        def deletes?(node)
          IN_PLACE_WITH_ARGUMENT.include?(node.method_name) && node.arguments? && !(node.first_argument.str_type? && node.parent&.call_type?)
        end

        # `x` of `x[:a].first`: the variable (or the call) an element is read from
        def root(node)
          node = node.children.first while node&.begin_type? && node.children.one?
          node = root(node.receiver) if node&.call_type? && node.receiver && ELEMENT.include?(node.method_name) && !node.block_node
          node
        end

        # `LIST.first(2)`, `LIST[0, 2]`, `LIST[1..]`: an Array of its own, of the same elements
        def slice?(node)
          node = node.children.first while node&.begin_type? && node.children.one?
          return false unless node&.call_type?

          case node.method_name
          when :first, :last then node.arguments?
          when :[] then node.arguments.size == 2 || node.first_argument&.range_type? || false
          else false
          end
        end

        # what a variable gets that is still part of something else: `h[:a]`, `h[:a] ||= []`, `h[:a] || []`,
        # `rows.find { … }`. Gives the variable of that, or nil.
        def shared_source(value)
          value = value.children.first while value&.begin_type? && value.children.one?
          case value&.type
          when *VARIABLES then value
          when :or_asgn, :op_asgn
            to = value.children.first
            to = root(to) if to.send_type?
            to if to && VARIABLES.include?(to.type)
          when :or then shared_source(value.children.first)
          when :send, :csend
            found = root(value)
            found if !found.equal?(value) && found && VARIABLES.include?(found.type)
          when :block, :numblock, :itblock
            call = value.send_node
            return unless SEARCH.include?(call.method_name) && call.receiver

            found = root(call.receiver)
            found if found && VARIABLES.include?(found.type)
          end
        end

        # each change in place under a node: [the node that makes it, the variable that holds it, the part changed]
        def changes(node)
          node.each_node(:send, :csend, :op_asgn, :or_asgn, :and_asgn).filter_map do |n|
            next unless (what = changed(n)) && (var = root(what)) && VARIABLES.include?(var.type)

            [n, var, what]
          end
        end

        # the nodes of this method, not of one defined inside it
        def own(body, *types)
          body.each_node(*types).reject { |n| n.each_ancestor(:any_def).any? { |d| !d.equal?(body.parent) && inside?(d, body) } }
        end

        def inside?(node, body) = node.equal?(body) || node.each_ancestor.any? { |a| a.equal?(body) }

        # the assignment that a variable has its value from at a change
        def last_before(writes, change)
          (writes || []).select { |w| after?(change, w) && !exclusive?(change, w) }.max_by { |w| w.source_range.begin_pos }
        end

        def parameter_of_inner_block?(node, name, body)
          node.each_ancestor(:block, :numblock, :itblock).any? { |b| inside?(b, body) && parameter?(b, name) }
        end

        def parameter?(block, name)
          block.block_type? ? block.arguments.each_descendant(:arg).any? { |a| a.children.first == name } : %i[it _1 _2].include?(name)
        end

        def after?(node, other) = node.source_range.begin_pos >= other.source_range.end_pos

        # the innermost loop or block around both nodes, inside `scope`: what's before in it may run after
        def loop_around(node, other, scope)
          node.each_ancestor(*LOOPS).take_while { |a| !a.equal?(scope) }.find { |a| other.each_ancestor.any? { |b| b.equal?(a) } }
        end

        # In two branches of the same `if` or `case`, only one of them runs
        def exclusive?(node, other)
          branch = node.each_ancestor(:if, :case, :case_match).find { |a| other.each_ancestor.any? { |b| b.equal?(a) } }
          return false unless branch

          of = ->(n) { [n, *n.each_ancestor].find { |a| a.parent.equal?(branch) } }
          a = of.(node)
          b = of.(other)
          !a.equal?(b) && !a.equal?(branch.children.first) && !b.equal?(branch.children.first)
        end

        def in_loop_together?(node, other, scope) = !loop_around(node, other, scope).nil?

        # is a statement whose value nobody takes
        def unused_value?(node)
          parent = node.parent
          return true if parent.nil?
          return false unless parent.type?(:begin, :kwbegin)

          !parent.children.last.equal?(node) || (parent.parent.nil? && parent.begin_type?)
        end
      end
    end
  end
end
