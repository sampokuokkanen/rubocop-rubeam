# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # Gems that don't run on RuBEAM. A gem's C extension can't be loaded there: RuBEAM has its own
      # `sqlite3`, `nokogiri`, `bcrypt`, `ruby-vips`, `json`, `bigdecimal`, `date` and `websocket-driver`.
      #
      # `require: false` keeps a gem of the CRuby side (a server, a deploy tool) out of
      # the program. `Gems` in the configuration adds to the list, or takes from it (`pg: false`).
      #
      # @example
      #   # bad
      #   gem "pg"
      #
      #   # good
      #   gem "sqlite3"
      class GemSupport < Base
        C_EXTENSION = "It's a C extension%s"
        GEMS = {
          "pg" => "SQLite is the only database: use `sqlite3`.", "mysql2" => "SQLite is the only database: use `sqlite3`.",
          "trilogy" => "SQLite is the only database: use `sqlite3`.",
          "redcarpet" => "It's a C extension. A Markdown gem in Ruby, such as `kramdown`, may do.",
          "commonmarker" => "It's a native extension. A Markdown gem in Ruby, such as `kramdown`, may do.",
          "oj" => "It's a C extension. Use `json`.", "yajl-ruby" => "It's a C extension. Use `json`.",
          "msgpack" => "It's a C extension.", "google-protobuf" => "It's a C extension.", "grpc" => "It's a C extension.",
          "onnxruntime" => "It calls a C library through `ffi`.", "ffi" => "It calls C libraries.", "rmagick" => "It's a C extension. Use `ruby-vips`.",
          "hiredis" => "It's a C extension: `redis` works without it.", "hiredis-client" => "It's a C extension: `redis-client` works without it.",
          "falcon" => "It runs on fibers and a C extension. `rubeam serve` is the server.",
          "async" => "It runs on fibers. Use threads.",
          "sentry-ruby" => "It adds its modules to other classes while the program runs, and doesn't start.",
          "sentry-rails" => "It adds its modules to other classes while the program runs, and doesn't start.",
        }.freeze
        MSG = "`%<name>s` doesn't run on RuBEAM. %<why>s"
        RESTRICT_ON_SEND = %i[gem].freeze

        def on_send(node)
          return unless node.receiver.nil? && node.first_argument&.str_type?

          name = node.first_argument.value
          why = gems[name]
          return if !why || not_required?(node) || only_for_development?(node)

          add_offense(node, message: format(MSG, name:, why:))
        end

        private

        def gems = @gems ||= GEMS.merge(cop_config["Gems"].to_h)

        def not_required?(node) = node.last_argument.hash_type? && node.last_argument.pairs.any? { |p| p.key.value == :require && p.value.false_type? }

        def only_for_development?(node)
          group = node.each_ancestor(:block).find { |b| b.method?(:group) }
          group && group.send_node.arguments.select(&:sym_type?).none? { |a| a.value == :production }
        end
      end
    end
  end
end
