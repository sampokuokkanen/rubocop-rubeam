# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # Syntax that RuBEAM doesn't have, or (the flip-flop) takes for something else without an error.
      # A constant can be changed in place by its name, but not through a class that's known only when it runs.
      #
      # @example
      #   # bad
      #   END { close }
      #   DATA.read
      #   lines.select { |l| true if (l == "a")..(l == "b") }
      #   list.each { |x; tmp| tmp = x }
      #   ->(*rest, last) { last }
      #   self.class::NAMES << name
      #
      #   # good
      #   at_exit { close }
      #   File.read("#{__dir__}/data.txt")
      #   list.each { |x| tmp = x }
      #   ->(*all) { all.last }
      #   Shop::NAMES << name
      class UnsupportedSyntax < Base
        include Values
        extend AutoCorrector

        MSG = "RuBEAM doesn't have %<what>s. %<use>s"

        def on_postexe(node)
          offend(node.loc.keyword, "`END { … }`", "Use `at_exit { … }`.") { |c| c.replace(node.loc.keyword, "at_exit") }
        end

        def on_preexe(node) = offend(node.loc.keyword, "`BEGIN { … }`", "Put the code at the top of the file.")

        def on_iflipflop(node) = offend(node, "the flip-flop, and takes it for a Range, which is always true", "Keep the state in a variable.")
        alias on_eflipflop on_iflipflop

        def on_const(node)
          offend(node, "`DATA`", "Read the text from a file.") if node.short_name == :DATA && node.namespace.nil? && processed_source.raw_source.match?(/^__END__$/)
        end

        def on_shadowarg(node) = offend(node, "variables of a block's own (`|x; y|`)", "Give the variable a name that the method doesn't use.")

        def on_complex(node) = offend(node, "complex numbers", "")

        # ->(*a, b) { }
        def on_block(node)
          args = node.arguments.children
          rest = args.index { |a| a.restarg_type? }
          after = rest && args.drop(rest + 1).find { |a| a.type?(:arg, :mlhs) }
          return unless after && (node.lambda? || node.method?(:define_method) || args.any?(&:optarg_type?))

          offend(after, "a parameter after a splat in a lambda, or in a block with a default", "Take it from the splat's Array.")
        end

        # self.class::LIST << 1, self.class::NAMES[:a] ||= 1
        def on_send(node)
          const = changed(node) && root(changed(node))
          return unless const&.const_type? && const.namespace && !const.namespace.type?(:const, :cbase) && collection?(const)

          offend(node, "changes of a constant through `#{const.namespace.source}::`", "Name its class.")
        end
        alias on_csend on_send
        alias on_op_asgn on_send
        alias on_or_asgn on_send
        alias on_and_asgn on_send

        private

        # (what this file gives a constant of that name can be something else, with a `push` of its own)
        def collection?(const)
          given = processed_source.ast.each_node(:casgn).select { |n| n.children[1] == const.short_name }.filter_map { |n| n.children[2] }
          given.empty? || given.any? { |value| value.type?(:array, :hash, :str, :dstr) }
        end

        def offend(where, what, use, &) = add_offense(where, message: format(MSG, what:, use:).strip, &)
      end
    end
  end
end
