# frozen_string_literal: true

require_relative "test_helper"

# test/examples/<cop>.rb has small programs, each after a line `#### bad …` or `#### good …`.
#
# A bad one has an offense of that cop, a good one none of any. With RUBEAM=<path of the
# executable> each also runs on both: RuBEAM must print something else than CRuby for a
# bad one, and the same for a good one and for a corrected one. So no cop reports what works,
# and none corrects to what doesn't. (RAILS=<a Rails checkout> for those marked `rails`.)
class ExamplesTest < Minitest::Test
  RUBEAM = ENV.fetch("RUBEAM", nil)
  RAILS = ENV.fetch("RAILS", nil)
  LIBS = %w[activesupport activemodel activerecord].flat_map { |l| ["-I", "#{RAILS}/#{l}/lib"] }
  Example = Struct.new(:cop, :kind, :name, :source, :rails, :fixed)

  EXAMPLES = Dir[File.expand_path("examples/*.rb", __dir__)].sort.flat_map do |file|
    cop = RuboCop::Cop::Rubeam.const_get(File.basename(file, ".rb").split("_").map(&:capitalize).join)
    File.read(file).split(/^#### /).drop(1).map do |text|
      title, source = text.split("\n", 2)
      kind, name = title.split(" ", 2)
      Example.new(cop, kind, name.delete_suffix(" (rails)"), source, name.end_with?(" (rails)"))
    end
  end

  EXAMPLES.each do |e|
    define_method(:"test_#{e.cop.badge.cop_name}_#{e.kind}_#{e.name.tr(" ", "_")}") do
      offenses, fixed = Cops.inspect_source(e.source, file: "app/models/x.rb", config: Cops.config(schema))
      own, others = offenses.partition { |o| o.cop_name == e.cop.badge.to_s }
      assert_empty others.map(&:message)
      if e.kind == "bad"
        refute_empty own, "no offense in:\n#{e.source}"
        assert_empty Cops.inspect_source(fixed, file: "app/models/x.rb", config: Cops.config(schema)).first.map(&:message), fixed if fixed != e.source
      else
        assert_empty own.map(&:message), e.source
      end
      on_rubeam(e, fixed) if RUBEAM && (RAILS || !e.rails)
    end
  end

  def self.test_order = :alpha

  private

  def schema = { "Rubeam/AttributeInPlace" => Cops::DEFAULTS["Rubeam/AttributeInPlace"].merge("SchemaPaths" => [File.expand_path("schema.rb", __dir__)]) }

  def on_rubeam(example, fixed)
    expected = run_with(:ruby, example.source, example.rails)
    got = run_with(:rubeam, example.source, example.rails)
    return assert_equal(expected, got, example.source) if example.kind == "good"

    refute_equal expected, got, "RuBEAM prints the same: this isn't bad\n#{example.source}"
    return if fixed == example.source

    assert_equal expected, run_with(:ruby, fixed, example.rails), "the correction changes the program\n#{fixed}"
    assert_equal expected, run_with(:rubeam, fixed, example.rails), "the correction isn't enough\n#{fixed}"
  end

  # what it prints, and that it failed (not how: the messages differ)
  def run_with(what, source, rails)
    Dir.mktmpdir do |dir|
      File.write("#{dir}/x.rb", source)
      command = what == :ruby ? ["ruby", "-W0"] : [RUBEAM, "--compile"]
      out, status = Open3.capture2({ "RUBYOPT" => nil, "RUBYLIB" => nil, "BUNDLE_GEMFILE" => nil }, *command, *(rails ? LIBS : []), "x.rb", stdin_data: "", err: File::NULL, chdir: dir)
      [out, status.success?]
    end
  end
end
