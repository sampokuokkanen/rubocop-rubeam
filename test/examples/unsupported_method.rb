#### bad eval
p eval("1 + 1")
#### bad open3
require "open3"
p Open3.capture2("cat", stdin_data: "x").first
#### bad enumerator
p Enumerator.new { |y| y << 1; y << 2 }.to_a
#### bad srand
srand(1)
p rand(1000)
#### bad lgamma
p Math.lgamma(5).first.round(3)
#### bad fiber
f = Fiber.new { 1 }
p f.resume
#### bad popen
p IO.popen("echo hi", &:read)
#### bad spawn
Process.wait(spawn("true"))
p $?.success?
#### bad a refinement of a method that's there
module Loud
  refine(String) { def upcase = "LOUD" }
end
using Loud
p "a".upcase
#### bad a refinement of one's own class
class Post; end
module Loud
  refine(Post) { def loud = "P" }
end
using Loud
p Post.new.loud
#### good a refinement
module Loud
  refine(String) { def loud = upcase }
end
using Loud
p "a".loud
#### good a seed
p Random.new(1).rand(10)
#### bad extending with a block (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:notes) { |t| t.string :title } }
class Note < ActiveRecord::Base; end
p Note.extending { def total = count }.total
#### good extending (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:notes) { |t| t.string :title } }
class Note < ActiveRecord::Base; end
module Totals
  def total = count
end
p Note.extending(Totals).total
#### bad ractor
p Ractor.new { 1 }.value
#### bad a callback for certificates
require "openssl"
context = OpenSSL::SSL::SSLContext.new
context.verify_callback = ->(ok, _store) { ok }
p 1
#### bad the same among parameters
require "openssl"
OpenSSL::SSL::SSLContext.new.set_params(verify_callback: ->(ok, _store) { ok })
p 1
#### bad a new key
require "openssl"
p OpenSSL::PKey::RSA.new(2048).private?
#### bad a new key by its curve
require "openssl"
p OpenSSL::PKey::EC.generate("prime256v1").private?
#### bad a new certificate
require "openssl"
p OpenSSL::X509::Certificate.new.version
#### bad a request for one
require "openssl"
p OpenSSL::X509::Request.new.version
#### bad open-uri
require "open-uri"
require "socket"
tcp = TCPServer.new("127.0.0.1", 0)
Thread.new { c = tcp.accept; nil while c.gets != "\r\n"; c.write("HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nhi"); c.close }
p URI.open("http://127.0.0.1:#{tcp.addr[1]}/").read
#### good tls
require "net/http"
http = Net::HTTP.new("localhost", 1)
http.use_ssl = true
http.verify_mode = OpenSSL::SSL::VERIFY_PEER
http.verify_callback = nil
p http.use_ssl?
context = OpenSSL::SSL::SSLContext.new
context.set_params(verify_hostname: true)
p context.verify_mode
begin
  OpenSSL::PKey::RSA.new("no key")
rescue OpenSSL::PKey::PKeyError
  p :read
end
#### good without one
p `echo hi`, system("true")
p [1, 2].each_slice(1).to_a, Random.new.rand(1), Random.rand(1)
#### good a method of one's own
class Shell
  def eval(text) = text.upcase
  def run = eval("a")
end
p Shell.new.run
#### bad a refinement with an alias
module Long
  refine String do
    def long = size > 2
    alias longer long
  end
end
using Long
p "abc".long
#### bad a refinement with a define_method
module Long
  refine String do
    define_method(:long) { size > 2 }
  end
end
using Long
p "abc".long
#### bad a refinement with a private method
module Long
  refine String do
    def long = enough?

    private

    def enough? = size > 2
  end
end
using Long
p "abc".long
#### bad a refinement with nothing in it
module Long
  refine String do
  end
end
using Long
p "abc".size
#### bad a refinement with a module's methods
module Sizes
  def long = size > 2
end
module Long
  refine String do
    import_methods Sizes
  end
end
using Long
p "abc".long
#### good a refinement with two
module Long
  refine String do
    def long = size > 2
    def longer(by = 1) = size > 2 + by
  end
end
using Long
p "abc".long, "abc".longer
