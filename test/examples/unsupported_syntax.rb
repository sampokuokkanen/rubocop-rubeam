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
#### bad a rational
p 3r + 1
#### good at_exit
at_exit { puts "end" }
puts "start"
#### good a splat
last = ->(*all) { all.last }
p last.call(1, 2)
p [[1, 2, 3]].map { |*a, b| b }
#### good Rational
p Rational("1.5") + 1
#### good a range
p (1..3).include?(2)
