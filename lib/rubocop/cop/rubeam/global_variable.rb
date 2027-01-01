# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # RuBEAM has no global variables, but `$stdout`, `$stderr`, `$stdin`, `$0`,
      # `$PROGRAM_NAME`, `$LOAD_PATH`, `$DEBUG`, `$?` and the last match's (`$~`, `$1`), to read only,
      # and `$VERBOSE`.
      #
      # @example
      #   # bad
      #   $redis = Redis.new
      #   rescue => e; log($!)
      #
      #   # good
      #   module Store
      #     def self.redis = @redis ||= Redis.new
      #   end
      #   rescue => e; log(e)
      class GlobalVariable < Base
        MSG = "RuBEAM has no global variables. Keep `%<name>s` on a class or a module, or pass it on."
        MSG_ASSIGNED = "`%<name>s` can't be assigned on RuBEAM."
        MSG_ERROR = "RuBEAM doesn't have `%<name>s`. Name the exception: `rescue => e`."
        THERE = %i[$stdout $stderr $stdin $0 $PROGRAM_NAME $LOAD_PATH $: $? $~ $& $` $' $+ $, $/ $DEBUG $VERBOSE].to_set.freeze
        SET = %i[$VERBOSE].freeze

        def on_gvar(node)
          name = node.children.first
          return if THERE.include?(name)

          add_offense(node, message: format(%i[$! $@].include?(name) ? MSG_ERROR : MSG, name:))
        end

        def on_gvasgn(node)
          name = node.children.first
          return if SET.include?(name)

          add_offense(node.loc.name, message: format(THERE.include?(name) ? MSG_ASSIGNED : MSG, name:))
        end
      end
    end
  end
end
