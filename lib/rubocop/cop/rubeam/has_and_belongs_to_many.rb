# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # `has_and_belongs_to_many` makes a class, which RuBEAM compiles where a model's body, or a
      # concern's `included do`, has it with a name written there. Elsewhere it raises.
      #
      # @example
      #   # bad
      #   %i[tags labels].each { |name| has_and_belongs_to_many name }
      #   has_and_belongs_to_many :tags if tags?
      #
      #   # good
      #   has_and_belongs_to_many :tags
      #   has_and_belongs_to_many :labels
      class HasAndBelongsToMany < Base
        MSG = "`has_and_belongs_to_many` raises here on RuBEAM. Write it in the model's own body, with the name."
        RESTRICT_ON_SEND = %i[has_and_belongs_to_many].freeze

        def on_send(node)
          # (with a block of its own: methods for the association)
          around = (node.block_node || node).parent
          around = around.parent if around&.begin_type?
          own = around.nil? || around.class_type? || (around.any_block_type? && around.method?(:included))
          add_offense(node.loc.selector) unless own && node.receiver.nil? && node.first_argument&.type?(:sym, :str)
        end
      end
    end
  end
end
