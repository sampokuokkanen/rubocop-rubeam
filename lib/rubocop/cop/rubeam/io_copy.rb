# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # A StringIO is a value on RuBEAM: an object that's made with one writes to a copy
      # of its own, and the variable's stays empty, **without an error**.
      #
      # @example
      #   # bad
      #   io = StringIO.new
      #   gz = Zlib::GzipWriter.new(io)
      #   gz.write(text)
      #   gz.close
      #   io.string
      #
      #   # good: take the result from what gives it back
      #   gz = Zlib::GzipWriter.new(StringIO.new)
      #   gz.write(text)
      #   gz.finish.string
      class IoCopy < Base
        MSG = "`%<with>s` writes to a copy of `%<io>s` on RuBEAM, so there's nothing in it to read here. Take the result from that object."
        READS = %i[string read rewind gets each_line size length pos].to_set.freeze

        def on_lvasgn(node)
          name, value = *node.children
          return unless value&.send_type? && value.method?(:new) && value.receiver&.const_type? && value.receiver.short_name == :StringIO

          scope = node.each_ancestor(:any_def, :block).first || processed_source.ast
          taken = scope.each_node(:send).find { |n| n.method?(:new) && n.receiver&.const_type? && n.arguments.any? { |a| a.lvar_type? && a.children.first == name } }
          return unless taken

          scope.each_node(:send).each do |n|
            next unless READS.include?(n.method_name) && n.receiver&.lvar_type? && n.receiver.children.first == name
            next unless n.source_range.begin_pos > taken.source_range.end_pos

            add_offense(n, message: format(MSG, with: taken.receiver.source, io: name))
            break
          end
        end
      end
    end
  end
end
