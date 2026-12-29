#### bad gzip
require "stringio"
require "zlib"
io = StringIO.new
gz = Zlib::GzipWriter.new(io)
gz.write("text")
gz.close
p io.string.empty?
#### bad a writer of one's own
require "stringio"
class Lines
  def initialize(io) = @io = io
  def add(line) = @io << line << "\n"
end
io = StringIO.new
lines = Lines.new(io)
lines.add("a")
puts io.string
#### good the writer's own result
require "stringio"
require "zlib"
gz = Zlib::GzipWriter.new(StringIO.new)
gz.write("text")
p Zlib::GzipReader.new(StringIO.new(gz.finish.string)).read
#### good a variable's own
require "stringio"
io = StringIO.new
io.puts "a"
p io.string
