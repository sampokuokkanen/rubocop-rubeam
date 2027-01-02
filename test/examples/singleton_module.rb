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
#### bad an Array of its
require "singleton"
class Conf
  include Singleton
  attr_accessor :theme
  def names = @names ||= ["x"]
  def sizes = @sizes ||= {}
end
Conf.instance.names
Conf.instance.sizes
conf = Conf.instance
conf.names << "a"
p Conf.instance.names, Conf.instance.sizes, Conf.instance.theme
#### bad a Hash of its
require "singleton"
class Conf
  include Singleton
  attr_accessor :theme
  def names = @names ||= ["x"]
  def sizes = @sizes ||= {}
end
Conf.instance.names
Conf.instance.sizes
conf = Conf.instance
conf.sizes[:a] = 1
p Conf.instance.names, Conf.instance.sizes, Conf.instance.theme
#### bad with a safe call
require "singleton"
class Conf
  include Singleton
  attr_accessor :theme
  def names = @names ||= ["x"]
  def sizes = @sizes ||= {}
end
Conf.instance.names
Conf.instance.sizes
conf = Conf.instance
conf&.theme = "dark"
p Conf.instance.names, Conf.instance.sizes, Conf.instance.theme
#### bad given if there is none
require "singleton"
class Conf
  include Singleton
  attr_accessor :theme
  def names = @names ||= ["x"]
  def sizes = @sizes ||= {}
end
Conf.instance.names
Conf.instance.sizes
conf ||= Conf.instance
conf.theme = "dark"
p Conf.instance.names, Conf.instance.sizes, Conf.instance.theme
#### bad in a block
require "singleton"
class Conf
  include Singleton
  attr_accessor :theme
  def names = @names ||= ["x"]
  def sizes = @sizes ||= {}
end
Conf.instance.names
Conf.instance.sizes
conf = Conf.instance
conf.theme = 0
2.times { conf.theme += 1 }
p Conf.instance.names, Conf.instance.sizes, Conf.instance.theme
#### bad tapped
require "singleton"
class Conf
  include Singleton
  attr_accessor :theme
  def names = @names ||= ["x"]
  def sizes = @sizes ||= {}
end
Conf.instance.names
Conf.instance.sizes
Conf.instance.tap { |conf| conf.theme = "dark" }
p Conf.instance.names, Conf.instance.sizes, Conf.instance.theme
#### bad in a variable of an object
require "singleton"
class Conf
  include Singleton
  attr_accessor :theme
  def names = @names ||= ["x"]
  def sizes = @sizes ||= {}
end
Conf.instance.names
Conf.instance.sizes
class Page
  def initialize = @conf = Conf.instance
  def paint = @conf.theme = "dark"
end
Page.new.paint
p Conf.instance.names, Conf.instance.sizes, Conf.instance.theme
#### good another method's variable
require "singleton"
class Conf
  include Singleton
  attr_accessor :theme
  def names = @names ||= ["x"]
  def sizes = @sizes ||= {}
end
Conf.instance.names
Conf.instance.sizes
def one
  conf = Conf.instance
  conf.names.size
end
def two
  conf = [1]
  conf << 2
end
p one, two
p Conf.instance.names, Conf.instance.sizes, Conf.instance.theme
#### good a block's own
require "singleton"
class Conf
  include Singleton
  attr_accessor :theme
  def names = @names ||= ["x"]
  def sizes = @sizes ||= {}
end
Conf.instance.names
Conf.instance.sizes
conf = Conf.instance
p conf.names, [[1]].each { |conf| p conf.size }.size
puts [[3, 1]].map { |conf| conf.sort!; conf.first }.sum
p Conf.instance.names, Conf.instance.sizes, Conf.instance.theme
#### good another value by then
require "singleton"
class Conf
  include Singleton
  attr_accessor :theme
  def names = @names ||= ["x"]
  def sizes = @sizes ||= {}
end
Conf.instance.names
Conf.instance.sizes
conf = Conf.instance
p conf.names
conf = []
conf << 1
p conf
p Conf.instance.names, Conf.instance.sizes, Conf.instance.theme
#### bad in its own method
require "singleton"
class Conf
  include Singleton
  attr_accessor :theme
  def self.paint
    conf = instance
    conf.theme = "dark"
  end
end
Conf.paint
p Conf.instance.theme
#### good with a Mutex
require "singleton"
class Conf
  include Singleton
  attr_accessor :theme
  def initialize = @lock = Mutex.new
  def self.paint = instance.theme = "dark"
end
Conf.paint
p Conf.instance.theme
