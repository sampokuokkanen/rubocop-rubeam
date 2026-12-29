# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # Syntax that RuBEAM doesn't have, or (the flip-flop) takes for something else without an error.
      #
      # @example
      #   # bad
      #   END { close }
      #   DATA.read
      #   lines.select { |l| true if (l == "a")..(l == "b") }
      #   list.each { |x; tmp| tmp = x }
      #   ->(*rest, last) { last }
      #   3r
      #
      #   # good
      #   at_exit { close }
      #   File.read("#{__dir__}/data.txt")
      #   list.each { |x| tmp = x }
      #   ->(*all) { all.last }
      #   Rational(3)
      class UnsupportedSyntax < Base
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

        def on_rational(node) = offend(node, "`3r`", "Use `Rational(…)`.") { |c| c.replace(node, "Rational(\"#{node.source.delete_suffix("r")}\")") }
        def on_complex(node) = offend(node, "complex numbers", "")

        # ->(*a, b) { }
        def on_block(node)
          args = node.arguments.children
          rest = args.index { |a| a.restarg_type? }
          after = rest && args.drop(rest + 1).find { |a| a.type?(:arg, :mlhs) }
          return unless after && (node.lambda? || node.method?(:define_method) || args.any?(&:optarg_type?))

          offend(after, "a parameter after a splat in a lambda, or in a block with a default", "Take it from the splat's Array.")
        end

        private

        def offend(where, what, use, &) = add_offense(where, message: format(MSG, what:, use:).strip, &)
      end
    end
  end
end
