# frozen_string_literal: true

require "rubocop"
require "rubocop/rubeam/version"
require "rubocop/rubeam/plugin"
require "rubocop/cop/rubeam/values"
Dir[File.join(__dir__, "rubocop/cop/rubeam/*.rb")].sort.each { |f| require f }
