#### bad each on a variable
rows = [{ n: 1 }, { n: 2 }]
rows.each { |row| row[:double] = row[:n] * 2 }
p rows
#### bad each over several lines
rows = [{ n: 1 }, { n: 2 }]
rows.each do |row|
  row[:odd] = true if row[:n].odd?
end
p rows
#### bad each on an ivar
class Report
  def initialize = @rows = [{ n: 1 }]
  def finish
    @rows.each { |row| row[:done] = true }
    @rows
  end
end
p Report.new.finish
#### bad a string
names = [+"a", +"b"]
names.each { |name| name << "!" }
p names
#### bad with an index
rows = [{ n: 1 }]
rows.each_with_index { |row, i| row[:i] = i }
p rows
#### bad a hash's values
groups = { a: [2, 1], b: [3] }
groups.each { |key, list| list.sort! }
p groups
#### bad each_value
groups = { a: [2, 1], b: [3] }
groups.each_value { |list| list << 0 }
p groups
#### bad inside the element
rows = [{ list: [1] }]
rows.each { |row| row[:list] << 2 }
p rows
#### bad an element of a hash
data = { rows: [{ n: 1 }] }
data[:rows].each { |row| row[:n] += 1 }
p data
#### bad the chosen ones
rows = [{ n: 1 }, { n: 2 }]
rows.select { |row| row[:n] == 1 }.each { |row| row[:one] = true }
p rows
#### bad a list that a block was given
rows = [{ n: 1 }, { n: 2 }]
rows.group_by { |row| row[:n].odd? }.each_value do |group|
  group.each { |row| row[:size] = group.size }
end
p rows
#### bad an argument
def number(rows)
  rows.each { |row| row[:x] = 1 }
  nil
end
rows = [{ n: 1 }]
number(rows)
p rows
#### bad for
rows = [{ n: 1 }]
for row in rows do row[:x] = 1 end
p rows
#### bad it
rows = [{ n: 1 }]
rows.each { it[:x] = 1 }
p rows
#### bad two keys
rows = [{ n: 1 }]
rows.each do |row|
  row[:x] = 1
  row[:y] = 2
end
p rows
#### good the changed copy is what's kept
rows = [{ n: 1 }]
out = []
rows.each { |row| row[:x] = 1; out << row }
p out
#### good nobody reads the collection again
rows = [{ n: 1 }]
rows.each { |row| puts row[:n]; row[:n] = 2 }
#### good map
rows = [{ n: 1 }]
p rows.map { |row| row.merge(x: 1) }
#### good another variable
seen = []
[1, 2].each { |n| seen << n }
p seen
#### good a counter
count = Hash.new(0)
%w[a b a].each { |w| count[w] += 1 }
p count
#### good its own
[[1], [2]].each { |list| copy = list.dup; copy << 0; p copy }
#### good a new one each time
lines = %w[a b]
lines.each { |line| line = line.dup; line << "!"; puts line }
p lines
