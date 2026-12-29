#### bad registered
module Handlers
  ALL = []
  def self.add(name) = ALL << name
end
Handlers.add("a")
p Handlers::ALL
#### bad push
LIST = []
def add(x) = LIST.push(x)
add(1)
p LIST
#### good a hash's key
NAMES = {}
def add(k) = NAMES[k] = 1
add(:a)
p NAMES
#### good in the class's body
module Handlers
  ALL = []
  ALL << "a"
  def self.all = ALL
end
p Handlers.all
