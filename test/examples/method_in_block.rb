#### good class_eval
class Post; end
Post.class_eval do
  def summary = "x"
end
Post.instance_eval { def latest = 1 }
p Post.new.summary, Post.latest
#### bad class_eval of a variable
class Post; end
def open(model) = model.class_eval { def summary = "x" }
open(Post)
p Post.new.summary
#### bad class_eval in a condition
class Post; end
if Post
  Post.class_eval { def summary = "x" }
end
p Post.new.summary
#### bad class_eval in a method
class Post; end
def open_post = Post.class_eval { def summary = "x" }
open_post
p Post.new.summary
#### bad an object's
o = Object.new
def o.name = "x"
p o.name
#### bad outside the class
class Post; end
def Post.latest = 1
p Post.latest
#### bad nested
class Post
  def a
    def b = 1
    b
  end
end
p Post.new.a
#### bad an object's class
o = Object.new
class << o
  attr_accessor :name
end
o.name = 1
p o.name
#### good in the class
class Post
  class << self
    def latest = 1
  end

  def Post.first = 2
  def self.last = 3
end
p Post.latest, Post.first, Post.last
#### good in a constant's
Failure = Class.new(StandardError) do
  def message = "failed"
end
Point = Struct.new(:x) do
  def double = x * 2
end
p Failure.new.message, Point.new(2).double
#### good in a concern (rails)
require "active_support/all"
module Named
  extend ActiveSupport::Concern
  included do
    def name = "x"
  end
  class_methods do
    def named? = true
  end
end
class Post; include Named; end
p Post.new.name, Post.named?
#### good an association's (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:notes) { |t| t.string :title }
  create_table(:comments) { |t| t.references :note; t.integer :stars }
end
class Comment < ActiveRecord::Base; end
class Note < ActiveRecord::Base
  has_many :comments do
    def total = sum(:stars)
  end
end
note = Note.create!(title: "a")
note.comments.create!(stars: 2)
p note.comments.total
#### bad class_exec
class Box; end
Box.class_exec { def size = 1 }
p Box.new.size
#### bad module_exec
module Sized; end
Sized.module_exec { def size = 1 }
class Box
  include Sized
end
p Box.new.size
#### bad instance_eval in the class
class Box
  instance_eval { def size = 1 }
end
p Box.size
#### bad class_eval by another name
class Box; end
Other = Box
Other.class_eval { def size = 1 }
p Box.new.size
#### good class_eval in the class
class Box
  class_eval { def size = 1 }
  self.class_eval { def height = 2 }
end
Box.instance_eval { def depth = 3 }
p Box.new.size, Box.new.height, Box.depth
