#### bad with state
require "singleton"
class Registry
  include Singleton

  def names = @names ||= []
  def add(name) = names << name
end
Registry.instance.add("a")
p Registry.instance.names
#### good on the class
class Registry
  class << self
    def names = @names ||= []
    def add(name) = @names = names + [name]
  end
end
Registry.add("a")
p Registry.names
