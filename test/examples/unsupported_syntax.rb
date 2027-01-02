#### bad END
END { puts "end" }
puts "start"
#### bad DATA
puts DATA.read
__END__
hello
#### bad flip-flop
[1, 2, 3, 4].each { |x| puts x if (x == 2)..(x == 3) }
#### bad a block's own
x = 1
[2].each { |a; x| x = a }
p x
#### bad after a splat
last = ->(*rest, x) { x }
p last.call(1, 2)
#### good at_exit
at_exit { puts "end" }
puts "start"
#### good a splat
last = ->(*all) { all.last }
p last.call(1, 2)
p [[1, 2, 3]].map { |*a, b| b }
#### good Rational
p Rational("1.5") + 1, 3r + 1
#### good a range
p (1..3).include?(2)
#### bad a constant through the class
class Box
  NAMES = []
  def add(name) = self.class::NAMES << name
end
Box.new.add("a")
p Box::NAMES
#### bad a key of one
class Box
  SIZES = {}
  def self.size(name) = self::SIZES[name] ||= name.size
end
Box.size("a")
p Box::SIZES
#### good a constant by its name
class Box
  NAMES = []
  SIZES = {}
  def add(name) = NAMES << name
  def all = self.class::NAMES.dup << "z"
end
box = Box.new
box.add("a")
Box::SIZES[:a] = 1
p Box::NAMES, Box::SIZES, box.all
