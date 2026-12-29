#### bad text (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:notes) { |t| t.string :body } }
class Note < ActiveRecord::Base; end
note = Note.create!(body: "a")
note.body << "!"
note.save!
p Note.first.body
#### bad a key of a json column (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:notes) { |t| t.json :data } }
class Note < ActiveRecord::Base
  def seen!
    data["seen"] = true
    save!
  end
end
note = Note.create!(data: {})
note.data["theme"] = "dark"
note.save!
note.seen!
p Note.first.data
#### bad a list (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:notes) { |t| t.text :tags } }
class Note < ActiveRecord::Base
  serialize :tags, coder: JSON
end
note = Note.create!(tags: ["a"])
note.tags << "b"
note.save!
p Note.first.tags
#### good assigned (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:notes) { |t| t.string :body; t.json :data } }
class Note < ActiveRecord::Base; end
note = Note.create!(body: "a", data: {})
note.body += "!"
note.data = note.data.merge("theme" => "dark")
note[:body] = note[:body].upcase
note.save!
p Note.first.body, Note.first.data
#### good an association and a plain object (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:notes) { |t| t.string :body }
  create_table(:comments) { |t| t.references :note }
end
class Note < ActiveRecord::Base; has_many :comments; end
class Comment < ActiveRecord::Base; belongs_to :note; end
class Bag
  attr_reader :items
  def initialize = @items = []
end
note = Note.create!(body: "a")
note.comments << Comment.new
bag = Bag.new
bag.items << 1
p Note.first.comments.size, bag.items
