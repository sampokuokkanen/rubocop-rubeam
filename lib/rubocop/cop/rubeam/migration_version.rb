# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # RuBEAM runs migrations and schemas written for Rails 7.1 or later. An app whose
      # database is made from its schema, or by CRuby, needs nothing done for the older ones:
      # turn the cop off, or put them in `Exclude`.
      #
      # It isn't corrected: another version's defaults (a time's precision, an index's name)
      # would give another table.
      #
      # @example
      #   # bad
      #   class CreatePosts < ActiveRecord::Migration[6.1]
      #
      #   # good
      #   class CreatePosts < ActiveRecord::Migration[7.1]
      class MigrationVersion < Base
        MSG = "RuBEAM doesn't run migrations written for Rails %<version>s: 7.1 is the oldest. Run it with CRuby."
        OLDEST = Gem::Version.new("7.1")
        RESTRICT_ON_SEND = %i[[]].freeze

        def on_send(node)
          return unless node.receiver&.const_type? && %w[ActiveRecord::Migration ActiveRecord::Schema].include?(node.receiver.source.delete_prefix("::"))
          return unless (version = node.first_argument)&.type?(:float, :str)

          text = version.str_type? ? version.value : version.source
          add_offense(node, message: format(MSG, version: text)) if Gem::Version.new(text) < OLDEST
        end
      end
    end
  end
end
