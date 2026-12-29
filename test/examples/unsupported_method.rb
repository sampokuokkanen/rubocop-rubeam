#### bad eval
p eval("1 + 1")
#### bad open3
require "open3"
p Open3.capture2("cat", stdin_data: "x").first
#### bad enumerator
p Enumerator.new { |y| y << 1; y << 2 }.to_a
#### bad seed
p Random.new(1).rand(10)
#### bad fiber
f = Fiber.new { 1 }
p f.resume
#### bad popen
p IO.popen("echo hi", &:read)
#### bad spawn
Process.wait(spawn("true"))
p $?.success?
#### bad refinement
module Loud
  refine(String) { def loud = upcase }
end
using Loud
p "a".loud
#### bad ractor
p Ractor.new { 1 }.value
#### bad tls
require "net/http"
http = Net::HTTP.new("localhost", 1)
http.use_ssl = true
p http.use_ssl?
#### good without one
p `echo hi`, system("true")
p [1, 2].each_slice(1).to_a, Random.new.rand(1), Random.rand(1)
#### good a method of one's own
class Shell
  def eval(text) = text.upcase
  def run = eval("a")
end
p Shell.new.run
