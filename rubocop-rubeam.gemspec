# frozen_string_literal: true

require_relative "lib/rubocop/rubeam/version"

Gem::Specification.new do |spec|
  spec.name = "rubocop-rubeam"
  spec.version = RuboCop::Rubeam::VERSION
  spec.authors = ["Sampo Kuokkanen"]
  spec.summary = "RuboCop cops that find, and where they can fix, what an app has to change to run on RuBEAM"
  spec.license = "MIT"
  spec.homepage = "https://github.com/sampokuokkanen/rubocop-rubeam"
  spec.metadata = {
    "rubygems_mfa_required" => "true",
    "default_lint_roller_plugin" => "RuboCop::Rubeam::Plugin",
  }
  spec.required_ruby_version = ">= 3.4"
  spec.files = Dir["lib/**/*.rb", "config/*.yml", "README.md", "LICENSE.txt"]

  spec.add_dependency "lint_roller", "~> 1.1"
  spec.add_dependency "rubocop", ">= 1.75"
end
