# frozen_string_literal: true

require_relative "test_helper"

class CopTest < Minitest::Test
  C = RuboCop::Cop::Rubeam

  def offenses(source, cop, file:, extra: {})
    settings = { cop.badge.to_s => Cops::DEFAULTS.fetch(cop.badge.to_s).merge(extra) }
    Cops.inspect_source(source, cops: [cop], file: File.expand_path(file), config: Cops.config(settings)).first.map(&:message)
  end

  def test_migrations
    old = "class A < ActiveRecord::Migration[6.1]\nend\n"
    assert_match(/Rails 6.1/, offenses(old, C::MigrationVersion, file: "db/migrate/1_a.rb").first)
    assert_empty offenses(old.sub("6.1", "8.0"), C::MigrationVersion, file: "db/migrate/1_a.rb")
    assert_match(/Rails 7.0/, offenses("ActiveRecord::Schema[7.0].define {}\n", C::MigrationVersion, file: "db/schema.rb").first)
  end

  def test_gems
    gemfile = <<~RUBY
      source "https://rubygems.org"
      gem "rails"
      gem "pg", "~> 1.5"
      gem "falcon", require: false
      group(:development, :test) { gem "oj" }
      group(:production) { gem "hiredis" }
    RUBY
    found = offenses(gemfile, C::GemSupport, file: "Gemfile")
    assert_equal %w[pg hiredis], found.map { |m| m[/`([\w-]+)`/, 1] }
    found = offenses(gemfile, C::GemSupport, file: "Gemfile", extra: { "Gems" => { "pg" => false, "rails" => "No." } })
    assert_equal ["`rails` doesn't run on RuBEAM. No.", "hiredis"], [found[0], found[1][/`([\w-]+)`/, 1]]
  end

  def test_every_cop_is_configured_and_has_examples
    named = Cops::ALL.map { |c| c.badge.to_s }.sort
    assert_equal named, (Cops::DEFAULTS.keys - ["Rubeam"]).sort
    there = Dir[File.expand_path("examples/*.rb", __dir__)].map { |f| File.basename(f, ".rb").delete("_") }
    assert_equal %w[gemsupport migrationversion], named.map { |n| n.delete_prefix("Rubeam/").downcase } - there
  end

  # As an app has it: through the plugin, with its files excluded
  def test_through_the_command
    Dir.mktmpdir do |dir|
      Dir.mkdir("#{dir}/test")
      File.write("#{dir}/.rubocop.yml", <<~YAML)
        plugins:
          - rubocop-rubeam:
              plugin_class_name: RuboCop::Rubeam::Plugin
        AllCops:
          NewCops: disable
          SuggestExtensions: false
      YAML
      source = "rows = [{ n: 1 }]\nrows.each { |row| row[:x] = 1 }\np rows\n"
      File.write("#{dir}/a.rb", source)
      File.write("#{dir}/test/a_test.rb", source)
      # (in a process of its own: RuboCop remembers the first directory it was in, and -A changes files)
      command = [RbConfig.ruby, "-I", File.expand_path("../lib", __dir__), "-e", 'require "rubocop"; exit RuboCop::CLI.new.run(ARGV)', "--"]
      out, = Open3.capture2e(*command, "--only", "Rubeam", "-A", "--cache", "false", chdir: dir)
      assert_equal "rows = [{ n: 1 }]\nrows.map! { |row| row[:x] = 1; row }\np rows\n", File.read("#{dir}/a.rb"), out
      assert_equal source, File.read("#{dir}/test/a_test.rb")
    end
  end
end
