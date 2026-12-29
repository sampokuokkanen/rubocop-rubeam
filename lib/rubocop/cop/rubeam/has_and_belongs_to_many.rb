# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # `has_and_belongs_to_many` makes a class while the program runs, and raises on RuBEAM.
      #
      # @example
      #   # bad
      #   has_and_belongs_to_many :tags
      #
      #   # good
      #   has_many :taggings
      #   has_many :tags, through: :taggings
      class HasAndBelongsToMany < Base
        MSG = "`has_and_belongs_to_many` raises on RuBEAM. Use `has_many :through`, with a model for the join table."
        RESTRICT_ON_SEND = %i[has_and_belongs_to_many].freeze

        def on_send(node) = add_offense(node.loc.selector)
      end
    end
  end
end
