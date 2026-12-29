#### bad a counter
count = 0
add = ->(n) { count += n }
add.call(1)
p count
#### bad a list
seen = []
note = proc { |x| seen << x }
note.call(1)
p seen
#### bad a thread
seen = []
[1, 2].map { |n| Thread.new { seen << n } }.each(&:join)
p seen.sort
#### bad a cache
def lookups
  cache = {}
  find = lambda { |k| cache[k] ||= k.to_s }
  find.call(1)
  cache
end
p lookups
#### bad define_method
class Page
  views = 0
  define_method(:view) { views += 1 }
end
page = Page.new
page.view
p page.view
#### good a value
p [1, 2].map { |n| Thread.new { n * 2 } }.map(&:value)
#### good its own variables
twice = ->(n) { m = n; m += n; m }
p twice.call(2)
#### good each
sum = 0
[1, 2].each { |n| sum += n }
p sum
#### good a block in a lambda
total = ->(list) { sum = 0; list.each { |n| sum += n }; sum }
p total.call([1, 2])
#### good another lambda has one of that name
double = ->(n) { m = n; m * 2 }
triple = ->(n) { m = n; m += n; m + n }
p double.call(1), triple.call(1)
