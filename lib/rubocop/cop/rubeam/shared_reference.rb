# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # Two variables never hold the same Array, Hash, String or plain object on RuBEAM.
      # So a change in place of what a variable was given from another one, a Hash or an
      # Array isn't seen there, nor is a change of something already stored.
      # **No error is raised.**
      #
      # @example
      #   # bad
      #   list = @groups[key]
      #   list << item
      #
      #   rows << row
      #   row[:total] = 1
      #
      #   list = LIST       # (an Array, a Hash or a String of this file's)
      #   list << item
      #
      #   # good: change it where it is
      #   @groups[key] << item
      #
      #   # good: put it back, or store it once it's done
      #   list << item
      #   @groups[key] = list
      #
      #   row[:total] = 1
      #   rows << row
      class SharedReference < Base
        include Values

        MSG = "`%<name>s` is a copy of `%<from>s` on RuBEAM, which this doesn't change. " \
              "Change `%<from>s` itself, or assign it back."
        MSG_STORED = "What `%<into>s` got is a copy on RuBEAM, which this doesn't change. Change `%<name>s` before it's stored."
        STORE = %i[<< push append unshift prepend []= store].to_set.freeze

        def on_def(node)
          check(node.body, node) if node.body
        end
        alias on_defs on_def

        def on_new_investigation
          @collections = nil
          ast = processed_source.ast
          check(ast, ast) if ast
        end

        private

        def check(body, scope)
          found = own(body, :send, :csend, :op_asgn, :or_asgn, :and_asgn).filter_map do |n|
            next unless (what = changed(n)) && (var = root(what)) && var.lvar_type?

            [n, var.children.first]
          end
          return if found.empty?

          writes = own(body, :lvasgn).group_by { |n| n.children.first }
          found.each do |change, name|
            next if parameter_of_inner_block?(change, name, body)

            from_shared(change, name, writes, body, scope) || stored_before(change, name, writes, body)
          end
        end

        # `x = h[:k]` … `x << 1`
        def from_shared(change, name, writes, body, scope)
          write = last_before(writes[name], change)
          # (`x ||= …`, `a, x = …` have no value of their own here)
          return unless write && (value = write.children[1]) && (from = shared_source(value) || constant(value))
          return if from.lvar_type? && from.children.first == name
          return if put_back?(name, from, change, body)
          return unless !from.lvar_type? || read_later?(from, change, body, scope)
          return if inner_block_parameter?(from, body)

          where = value
          where = where.children.first while where.type?(:begin, :or, :or_asgn)
          add_offense(change, message: format(MSG, name:, from: first_line(where)))
        end

        # `LIST`, `LIST[:a]`, where the file says that it's a collection or a String
        def constant(value)
          found = root(value)
          return unless found&.const_type?

          @collections ||= processed_source.ast.each_node(:casgn).filter_map { |n| n.children[1] if n.children[2]&.type?(:array, :hash, :str, :dstr) }
          found if @collections.include?(found.short_name)
        end

        # `rows << x` … `x[:a] = 1`
        def stored_before(change, name, writes, body)
          store, into = own(body, :send, :ivasgn).filter_map { |n| (i = stored_in(n, name)) && [n, i] }.reverse.find do |n, _|
            after?(change, n) && !exclusive?(change, n) && in_same_function?(n, change) &&
              (writes[name] || []).none? { |w| after?(w, n) && w.source_range.begin_pos < change.source_range.begin_pos }
          end
          return unless store
          return if own(body, :send, :ivasgn).any? { |n| n.source_range.begin_pos > change.source_range.begin_pos && stored_in(n, name) == into }

          add_offense(change, message: format(MSG_STORED, name:, into:))
        end

        def stored_in(node, name)
          if node.ivasgn_type?
            node.children[0].to_s if node.children[1]&.lvar_type? && node.children[1].children.first == name
          elsif STORE.include?(node.method_name) && node.receiver && (last = node.last_argument)&.lvar_type? && last.children.first == name
            to = root(node.receiver)
            to.source if to && VARIABLES.include?(to.type) && !(to.lvar_type? && to.children.first == name)
          end
        end

        # assigned again to where it came from
        def put_back?(name, from, change, body)
          own(body, :send, :ivasgn, :lvasgn, :cvasgn).any? do |n|
            next unless after?(n, change) || n.each_descendant.any? { |d| d.equal?(change) }

            if n.send_type?
              n.method?(:[]=) && mentions?(n.last_argument, name) && root(n.receiver)&.source == from.source
            else
              n.children[0].to_s == from.source && mentions?(n.children[1], name)
            end
          end
        end

        def mentions?(node, name) = !node.nil? && node.each_node(:lvar).any? { |n| n.children.first == name }

        # In Ruby a caller's Hash or Array has the change too, so an element of a
        # method's own parameter counts as read again.
        def read_later?(from, change, body, scope)
          name = from.children.first
          return true if scope.type?(:any_def) && !from.parent.lvasgn_type? && scope.arguments.each_descendant(:arg, :kwarg).any? { |a| a.children.first == name }

          own(body, :lvar).any? do |n|
            n.children.first == name && (after?(n, change) || (!n.equal?(from) && in_loop_together?(n, change, nil)))
          end
        end

        def last_before(writes, change)
          (writes || []).select { |w| after?(change, w) && !exclusive?(change, w) }.max_by { |w| w.source_range.begin_pos }
        end

        # the nodes of this method, not of one defined inside it
        def own(body, *types)
          body.each_node(*types).reject { |n| n.each_ancestor(:any_def).any? { |d| !d.equal?(body.parent) && inside?(d, body) } }
        end

        def inside?(node, body) = node.equal?(body) || node.each_ancestor.any? { |a| a.equal?(body) }

        def in_same_function?(one, other)
          at = ->(n) { n.each_ancestor(:block, :numblock, :itblock).find { |b| b.lambda_or_proc? } }
          at.(one).equal?(at.(other))
        end

        # (what a block's own parameter is a copy of is BlockCopy's to say)
        def parameter_of_inner_block?(node, name, body)
          node.each_ancestor(:block, :numblock, :itblock).any? do |b|
            inside?(b, body) && (b.block_type? ? b.arguments.each_descendant(:arg).any? { |a| a.children.first == name } : %i[it _1 _2].include?(name))
          end
        end

        def inner_block_parameter?(from, body) = from.lvar_type? && parameter_of_inner_block?(from, from.children.first, body)

        def first_line(node) = node.source.lines.first.chomp
      end
    end
  end
end
