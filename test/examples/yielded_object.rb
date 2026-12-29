#### bad a method's result
class Config
  attr_accessor :name
end

module App
  def self.config = @config ||= Config.new
  def self.configure = yield(config)
end
App.configure { |c| c.name = "x" }
p App.config.name
#### bad a constant
class Config
  attr_accessor :name
end

module App
  CONFIG = Config.new
  def self.configure = yield(CONFIG)
end
App.configure { |c| c.name = "x" }
p App::CONFIG.name
#### bad with call
class Config
  attr_accessor :name
end

module App
  def self.config = @config ||= Config.new
  def self.configure(&block) = block.call(config)
end
App.configure { |c| c.name = "x" }
p App.config.name
#### good the ivar
class Config
  attr_accessor :name
end

module App
  def self.config = @config ||= Config.new
  def self.configure
    @config ||= Config.new
    yield(@config)
  end
end
App.configure { |c| c.name = "x" }
p App.config.name
