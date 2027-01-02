# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # A variable that's given a Singleton's `instance` has a copy of it on RuBEAM: what's changed
      # through the variable isn't in the instance. **No error is raised.** (A class whose
      # `initialize` makes a `Mutex` or a `Monitor` has one instance for the whole program, in variables too.)
      #
      # What a method of its own changes (`settings.add(1)`) isn't found.
      #
      # @example
      #   # bad
      #   settings = Settings.instance
      #   settings.theme = "dark"
      #   settings.names << "a"
      #
      #   Settings.instance.tap { |settings| settings.theme = "dark" }
      #
      #   # good
      #   Settings.instance.theme = "dark"
      class SingletonModule < Base
        include Values

        MSG = "`%<name>s` is a copy of `%<from>s` on RuBEAM, which this doesn't change. Write `%<from>s.…`, or make a `Mutex` in its `initialize`."
        CHANGES = %i[send csend op_asgn or_asgn and_asgn].freeze

        def on_new_investigation
          ast = processed_source.ast
          return unless ast

          given = ast.each_node(:lvasgn, :ivasgn).select { |n| instance?(value_of(n)) }
          given.group_by { |n| [n.type, n.children.first, scope_of(n)] }.each do |(type, name, scope), writes|
            all = of_scope(scope, type).select { |n| n.children.first == name }
            of_scope(scope, *CHANGES).each { |n| check(n, name, all, writes, scope) if variable(n)&.type == (type == :lvasgn ? :lvar : :ivar) }
          end
        end

        # `Settings.instance.tap { |s| s.theme = 1 }`
        def on_block(node)
          call = node.send_node
          return unless %i[tap then yield_self].include?(call.method_name) && instance?(call.receiver) && node.body

          name = node.first_argument&.children&.first
          node.body.each_node(*CHANGES) do |n|
            var = variable(n)
            next unless var&.lvar_type? && var.children.first == name && !parameter_of_inner_block?(n, name, node.body)

            add_offense(n, message: format(MSG, name:, from: call.receiver.source))
          end
        end

        private

        def check(node, name, writes, given, scope)
          return unless variable(node).children.first == name

          write = if name.start_with?("@")
            # (any method of the class can have run before)
            writes.first if writes.size == given.size
          else
            return if parameter_of_inner_block?(node, name, scope)

            last_before(writes, node)
          end
          add_offense(node, message: format(MSG, name:, from: value_of(write).source)) if given.any? { |g| g.equal?(write) }
        end

        # `Settings.instance`, and `instance` in a method of the class itself
        def instance?(value)
          return false unless value&.call_type? && value.method?(:instance) && !value.arguments?

          value.receiver ? value.receiver.const_type? : value.each_ancestor(:any_def, :sclass).first(2).any? { |n| n.type?(:defs, :sclass) }
        end

        # (`s ||= …` has its value beside it)
        def value_of(asgn) = asgn.children[1] || (asgn.parent if asgn.parent&.or_asgn_type?)&.children&.last

        # The variable that's changed by `x.a = 1`, `x.a += 1`, `x[:a] = 1`, `x << 1`, and by `x.names << 1`, `x.opts[:a] = 1`
        def variable(node)
          on = writer(node)
          unless on
            on = changed(node)
            on = on.receiver while on&.call_type? && on.receiver && (!on.arguments? || ELEMENT.include?(on.method_name) || IN_PLACE.include?(on.method_name))
          end
          on if on&.type?(:lvar, :ivar)
        end

        # `x` of `x.a = 1` (`x[:a] = 1` is a change of what's before the brackets)
        def writer(node)
          to = node.call_type? ? node : node.children.first
          to.receiver if to.call_type? && !%i[[] []=].include?(to.method_name) && (!node.call_type? || node.assignment_method?)
        end

        # A local variable belongs to its method, or to the class's body or the file around one; an instance's to the class
        def scope_of(node)
          kinds = node.type?(:ivasgn, :ivar) ? %i[class module sclass] : %i[any_def class module sclass]
          node.each_ancestor(*kinds).first || processed_source.ast
        end

        def of_scope(scope, *types)
          scope.each_node(*types).select { |n| scope_of(CHANGES.include?(n.type) ? variable(n) || n : n).equal?(scope) }
        end
      end
    end
  end
end
