# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # A record doesn't see an attribute's value changed in place on RuBEAM, and
      # doesn't save it. **No error is raised: `save!` says that it's saved.**
      #
      # The names of the columns are read from `db/schema.rb` (or `db/structure.sql`,
      # see `SchemaPaths`); without one, only text that's added to a method's result is
      # reported (`post.body << "!"`).
      #
      # @safety
      #   Receivers have no type, so a plain object's method of a column's name is taken
      #   for the column, and the correction calls its writer.
      #
      # @example
      #   # bad
      #   post.body << "!"
      #   user.settings["theme"] = "dark"
      #   post.tags << "ruby"            # a json column, or `serialize`
      #
      #   # good
      #   post.body += "!"
      #   user.settings = user.settings.merge("theme" => "dark")
      #   post.tags += ["ruby"]
      class AttributeInPlace < Base
        include Values
        extend AutoCorrector

        MSG = "A record on RuBEAM doesn't see `%<name>s` changed in place, and doesn't save it. Assign the new value."
        TEXT = %w[string text citext].to_set.freeze
        DATA = %w[json jsonb hstore text string].to_set.freeze
        TEXT_CALLS = %i[<< concat prepend insert replace clear].to_set.freeze
        COLUMN = /^\s*t\.(\w+)\s+"(\w+)"(.*)$/
        SERIALIZE = /^\s*serialize[ (]+:(\w+)/
        SQL_COLUMN = /"(\w+)"\s+(varchar|text|jsonb?|character varying|hstore)\b/i

        def on_send(node)
          return unless (what = changed(node)) && (attribute = attribute_of(what))

          text = text_argument?(node)
          return unless column?(attribute, node, text)

          text &&= !data?(attribute)
          add_offense(node, message: format(MSG, name: attribute.source)) { |corrector| fix(corrector, node, attribute, text) }
        end

        def on_op_asgn(node)
          return unless (what = changed(node)) && (attribute = attribute_of(what)) && column?(attribute, node, false)

          add_offense(node, message: format(MSG, name: attribute.source))
        end
        alias on_or_asgn on_op_asgn
        alias on_and_asgn on_op_asgn

        private

        # `user.settings` of `user.settings["a"]["b"] = 1`
        def attribute_of(what)
          node = root(what)
          return unless node.send_type? && !node.arguments? && !node.block_node && !node.method_name.end_with?("!", "?")

          # (its own, as a model's method calls it, or another's)
          node if node.receiver ? !node.receiver.const_type? : in_model?
        end

        def column?(attribute, change, text)
          types = columns[attribute.method_name.to_s]
          return text && change.method?(:<<) && !attribute.receiver.nil? && columns.empty? unless types
          return true if data?(attribute)

          text || (change.send_type? && change.method_name.end_with?("!") && types.intersect?(TEXT))
        end

        # holds an Array or a Hash: a json column, or a text one with `serialize`
        def data?(attribute)
          name = attribute.method_name.to_s
          columns[name]&.intersect?(%w[json jsonb hstore]) || serialized.include?(name)
        end

        def text_argument?(node)
          node.send_type? && TEXT_CALLS.include?(node.method_name) && node.first_argument&.type?(:str, :dstr)
        end

        def in_model? = processed_source.file_path.to_s.match?(%r{(\A|/)app/models/})

        def fix(corrector, node, attribute, text)
          return unless node.receiver.equal?(attribute) && attribute.send_type?

          to = attribute.receiver ? attribute.source : "self.#{attribute.source}"
          new =
            if node.method?(:[]=) && node.arguments.size == 2
              "#{to} = #{attribute.source}.merge(#{node.first_argument.source} => #{node.last_argument.source})"
            elsif node.method?(:<<) && !node.parent&.call_type?
              value = node.first_argument
              text ? "#{to} += #{value.source}" : "#{to} += [#{value.source}]"
            end
          corrector.replace(node, new) if new
        end

        # name => the types of the columns of that name
        def columns
          AttributeInPlace.columns(schema_paths)
        end

        # the attributes that this file, or a model, declares with `serialize`: a text column that holds data
        def serialized
          @serialized ||= AttributeInPlace.serialized(models) + processed_source.raw_source.scan(SERIALIZE).flatten
        end

        def models = File.join(config.base_dir_for_path_parameters, "app/models")

        def on_new_investigation
          @serialized = nil
        end

        def schema_paths = Array(cop_config["SchemaPaths"]).map { |p| File.expand_path(p, config.base_dir_for_path_parameters) }

        def self.columns(paths)
          @columns ||= {}
          @columns[paths] ||= paths.select { |p| File.file?(p) }.each_with_object(Hash.new { |h, k| h[k] = Set.new }) do |path, all|
            File.foreach(path) do |line|
              if (m = COLUMN.match(line))
                all[m[2]] << m[1] if DATA.include?(m[1])
              elsif path.end_with?(".sql")
                line.scan(SQL_COLUMN) { |name, type| all[name] << (type.downcase.start_with?("json", "hstore") ? type.downcase : "text") }
              end
            end
          end.tap { |h| h.default_proc = nil }
        end

        def self.serialized(dir)
          @serialized ||= {}
          @serialized[dir] ||= Dir[File.join(dir, "**/*.rb")].to_set { |f| File.read(f).scan(SERIALIZE) }.flatten.flatten.to_set
        end

        # a change to the schema gives RuboCop's cached results up
        def external_dependency_checksum
          require "digest"
          Digest::SHA1.hexdigest(schema_paths.select { |p| File.file?(p) }.map { |p| File.read(p) }.join + AttributeInPlace.serialized(models).to_a.sort.join(","))
        end
        public :external_dependency_checksum
        public :on_new_investigation
      end
    end
  end
end
