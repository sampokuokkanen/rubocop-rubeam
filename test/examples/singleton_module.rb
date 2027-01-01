#### bad set through a variable
require "singleton"
class Settings
  include Singleton
  attr_accessor :theme
end
settings = Settings.instance
settings.theme = "dark"
p Settings.instance.theme
#### bad a key
require "singleton"
class Names
  include Singleton
  def initialize = @names = {}
  def [](k) = @names[k]
  def []=(k, v)
    @names[k] = v
  end
end
names = Names.instance
names[:a] = 1
p Names.instance[:a]
#### good through instance
require "singleton"
class Registry
  include Singleton
  attr_accessor :theme
  def names = @names ||= []
  def add(name) = names << name
end
Registry.instance.add("a")
Registry.instance.theme = "dark"
registry = Registry.instance
p registry.names, registry.theme
#### good on the class
class Registry
  class << self
    def names = @names ||= []
    def add(name) = @names = names + [name]
  end
end
Registry.add("a")
p Registry.names
