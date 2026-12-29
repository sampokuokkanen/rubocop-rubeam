#### bad a struct
row = Struct.new(:name)
p row.new("a").name
#### bad data
def total(n) = Data.define(:amount).new(n)
p total(1).amount
#### bad an error
def failure = Class.new(StandardError)
p failure.superclass
#### good a constant
Row = Struct.new(:name)
Total = Data.define(:amount)
Failure = Class.new(StandardError)
class Point < Struct.new(:x); end
p Row.new("a").name, Total.new(1).amount, Failure.superclass, Point.new(1).x
#### good made and used
p Class.new(StandardError).new("x").message
module Helper; def hi = 1; end
p Class.new.include(Helper).new.hi
