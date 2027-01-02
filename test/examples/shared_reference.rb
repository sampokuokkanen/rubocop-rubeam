#### bad an element of a hash
groups = { a: [1] }
list = groups[:a]
list << 2
p groups
#### bad an element that's made
groups = {}
%w[a b a].each_with_index do |key, i|
  list = groups[key] ||= []
  list << i
end
p groups
#### bad an element of an ivar
class Tally
  attr_reader :rows

  def initialize = @rows = {}
  def add(key, n)
    row = @rows[key] ||= { sum: 0 }
    row[:sum] += n
  end
end
t = Tally.new
t.add(:a, 2)
p t.rows
#### bad a default
rows = Hash.new { |h, k| h[k] = { n: 0 } }
[1, 1, 2].each do |x|
  row = rows[x]
  row[:n] += 1
end
p rows
#### bad another variable
a = [1]
b = a
b << 2
p a
#### bad one that's found
rows = [{ n: 1 }, { n: 2 }]
row = rows.find { |r| r[:n] == 2 }
row[:x] = 1
p rows
#### bad the first
rows = [{ n: 1 }]
row = rows.first
row[:x] = 1
p rows
#### bad a tree
tree = {}
%w[ab ac].each do |word|
  node = tree
  word.each_char { |c| node = (node[c] ||= {}) }
end
p tree
#### bad stored, then changed
rows = []
row = {}
rows << row
row[:n] = 1
p rows
#### bad stored under a key
h = {}
list = []
h[:list] = list
list << 1
p h
#### bad stored in an ivar
class Box
  attr_reader :list

  def fill
    list = []
    @list = list
    list << 1
  end
end
b = Box.new
b.fill
p b.list
#### bad or an empty one
h = { a: [1] }
list = h[:a] || []
list << 2
p h
#### bad an argument's element
def add(groups, x)
  list = groups[:a]
  list << x
end
groups = { a: [] }
add(groups, 1)
p groups
#### good where it is
groups = { a: [1] }
groups[:a] << 2
p groups
#### good put back
groups = { a: [1] }
list = groups[:a]
list << 2
groups[:a] = list
p groups
#### good put back in an ivar's
class Tally
  attr_reader :rows

  def initialize = @rows = {}
  def add(key, n)
    row = @rows[key] || { sum: 0 }
    row[:sum] += n
    @rows[key] = row
  end
end
t = Tally.new
t.add(:a, 2)
p t.rows
#### good a copy that's asked for
base = { a: 1 }
other = base.dup
other[:b] = 2
p base, other
#### good stored at the end
rows = []
row = {}
row[:n] = 1
rows << row
p rows
#### good a new one after it's stored
groups = []
current = []
[1, 1, 2, 2].each do |n|
  if n == 2 && current.first == 1
    groups << current
    current = [n]
  else
    current << n
  end
end
groups << current
p groups
#### good the other isn't read again
first = [1]
list = first
list << 2
p list
#### good a String's delete
route = { "duration" => "123s" }
text = route["duration"]
p text.delete("s").to_i, route
#### bad a constant in a variable
LIST = []
def add(x)
  list = LIST
  list << x
end
add(1)
p LIST
#### good a constant
LIST = []
MAP = { a: [] }
def add(x)
  LIST << x
  MAP[:a].push(x)
end
add(1)
p LIST, MAP
#### good a slice of a constant
LIST = [1, 2, 3]
first = LIST.first(2)
first << 4
rest = LIST[1..]
rest << 5
two = LIST[0, 2]
two << 6
p LIST, first, rest, two
#### good a slice of a variable
list = [1, 2, 3]
head = list.first(2)
head << 4
p list, head
#### bad an element of a slice
LIST = [[1], [2]]
first = LIST.first(1)
first[0] << 3
p LIST
