# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # `instance` of a class that includes `Singleton` is a new object at each call on
      # RuBEAM: what a method changes in it is lost.
      #
      # @example
      #   # bad
      #   class Registry
      #     include Singleton
      #   end
      #
      #   # good: state of the class itself
      #   class Registry
      #     class << self
      #       def add(name) = @names = [*@names, name]
      #     end
      #   end
      class SingletonModule < Base
        MSG = "`instance` gives a new object at each call on RuBEAM, so its state is lost. Keep the state on the class, or " \
              "write `def self.instance = @instance ||= new` in a class that includes `RuBEAM::Shared`."
        RESTRICT_ON_SEND = %i[include].freeze

        def on_send(node)
          node.arguments.each { |a| add_offense(node, message: MSG) if a.const_type? && a.source.delete_prefix("::") == "Singleton" }
        end
      end
    end
  end
end
