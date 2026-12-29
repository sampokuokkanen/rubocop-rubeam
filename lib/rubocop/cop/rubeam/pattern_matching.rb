# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # RuBEAM doesn't compile `case/in`, `value => pattern` or `value in pattern` yet.
      #
      # A `case/in` that has plain values, constants and ranges only is corrected to
      # `case/when`, which asks the same (`===`).
      #
      # @example
      #   # bad
      #   case status
      #   in :new | :open then 1
      #   in Integer then 2
      #   else 3
      #   end
      #
      #   # good
      #   case status
      #   when :new, :open then 1
      #   when Integer then 2
      #   else 3
      #   end
      class PatternMatching < Base
        extend AutoCorrector

        MSG = "RuBEAM doesn't compile pattern matching yet. Use `case/when`, or read the values by their keys."
        PLAIN = %i[int float str sym nil true false const regexp irange erange].freeze

        def on_case_match(node)
          add_offense(node.loc.keyword) { |corrector| fix(corrector, node) }
        end

        def on_match_pattern(node)
          add_offense(node)
        end
        alias on_match_pattern_p on_match_pattern

        private

        def fix(corrector, node)
          return unless node.in_pattern_branches.all? { |b| b.children[1].nil? && values(b.pattern) }

          # without an else, `in` raises for a value that nothing matches, and `when` gives nil
          unless node.else?
            return if node.single_line? || !(node.condition.variable?)

            corrector.insert_before(node.loc.end, "else\n#{" " * (node.loc.end.column + 2)}raise NoMatchingPatternError, #{node.condition.source}.to_s\n#{" " * node.loc.end.column}")
          end

          node.in_pattern_branches.each do |b|
            corrector.replace(b.loc.keyword, "when")
            corrector.replace(b.pattern, values(b.pattern).map(&:source).join(", "))
          end
        end

        # `1 | :a | String` as [1, :a, String], or nil when there's more to it
        def values(pattern)
          case pattern.type
          when :match_alt
            sides = pattern.children.map { |c| values(c) }
            sides.flatten if sides.all?
          when *PLAIN then [pattern]
          end
        end
      end
    end
  end
end
