# frozen_string_literal: true

require "lint_roller"

module RuboCop
  module Rubeam
    # `plugins: [rubocop-rubeam]` in .rubocop.yml.
    class Plugin < LintRoller::Plugin
      def about
        LintRoller::About.new(name: "rubocop-rubeam", version: VERSION,
          homepage: "https://github.com/sampokuokkanen/rubocop-rubeam",
          description: "Finds what an app has to change to run on RuBEAM")
      end

      def supported?(context) = context.engine == :rubocop

      def rules(_context)
        LintRoller::Rules.new(type: :path, config_format: :rubocop, value: Pathname.new(__dir__).join("../../../config/default.yml"))
      end
    end
  end
end
