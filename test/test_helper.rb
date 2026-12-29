# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "minitest/autorun"
require "tmpdir"
require "open3"
require "rubocop-rubeam"

module Cops
  RUBY = RuboCop::TargetRuby::DEFAULT_VERSION > 3.4 ? RuboCop::TargetRuby::DEFAULT_VERSION : 3.4
  ALL = RuboCop::Cop::Rubeam.constants.map { |c| RuboCop::Cop::Rubeam.const_get(c) }.grep(Class).select { |c| c < RuboCop::Cop::Base }
  DEFAULTS = YAML.load_file(File.expand_path("../config/default.yml", __dir__))

  module_function

  def config(extra = {}, dir: Dir.pwd)
    RuboCop::Config.new({ "AllCops" => { "TargetRubyVersion" => RUBY } }.merge(DEFAULTS.transform_values(&:dup), extra), File.join(dir, ".rubocop.yml"))
  end

  # [offenses, the source with every correction made]
  def inspect_source(source, cops: ALL, file: "app/x.rb", config: Cops.config)
    offenses = nil
    10.times do
      processed = RuboCop::ProcessedSource.new(source, RUBY, file)
      processed.config = config
      processed.registry = RuboCop::Cop::Registry.new(cops)
      raise "syntax: #{processed.diagnostics.map(&:message)}" unless processed.valid_syntax?

      team = RuboCop::Cop::Team.new(cops.map { |c| c.new(config, autocorrect: true) }, config, raise_error: true, autocorrect: true, stdin: true)
      report = team.investigate(processed)
      offenses ||= report.offenses
      corrected = report.correctors.compact.reject(&:empty?).inject(RuboCop::Cop::Corrector.new(processed)) { |all, c| all.merge!(c) }.process
      break if corrected == source

      source = corrected
    end
    [offenses, source]
  end
end
