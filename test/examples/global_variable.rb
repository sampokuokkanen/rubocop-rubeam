#### bad one's own
$count = 1
p $count
#### bad the error
begin
  raise "a"
rescue
  p $!.message
end
#### bad output taken
require "stringio"
out = $stdout
$stdout = StringIO.new
puts "a"
text = $stdout.string
$stdout = out
p text
#### good the ones there are
$stdout.puts "a"
"abc" =~ /(b)/
p $1, $~[0], $0.class, $PROGRAM_NAME.class
`true`
p $?.success?
#### good quiet
$VERBOSE = nil
warn "x"
p $VERBOSE, $DEBUG
#### good on a module
module Store
  def self.count = @count ||= 1
end
p Store.count
