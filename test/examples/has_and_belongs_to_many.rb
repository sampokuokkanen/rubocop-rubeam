#### bad in a loop (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:notes) { |t| t.string :title }
  create_table(:labels) { |t| t.string :name }
  create_join_table(:notes, :labels)
end
class Label < ActiveRecord::Base; end
class Note < ActiveRecord::Base
  [:labels].each { |name| has_and_belongs_to_many name }
end
note = Note.create!(title: "a")
note.labels << Label.create!(name: "x")
p Note.first.labels.map(&:name)
#### good joined (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:notes) { |t| t.string :title }
  create_table(:labels) { |t| t.string :name }
  create_join_table(:notes, :labels)
end
class Label < ActiveRecord::Base; end
class Note < ActiveRecord::Base
  has_and_belongs_to_many :labels
end
note = Note.create!(title: "a")
note.labels << Label.create!(name: "x")
p Note.first.labels.map(&:name)
#### good through (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:notes) { |t| t.string :title }
  create_table(:labels) { |t| t.string :name }
  create_table(:labelings) { |t| t.references :note; t.references :label }
end
class Label < ActiveRecord::Base; end
class Labeling < ActiveRecord::Base
  belongs_to :note
  belongs_to :label
end
class Note < ActiveRecord::Base
  has_many :labelings
  has_many :labels, through: :labelings
end
note = Note.create!(title: "a")
note.labels << Label.create!(name: "x")
p Note.first.labels.map(&:name)
#### good with methods of its own (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:notes) { |t| t.string :title }
  create_table(:labels) { |t| t.string :name }
  create_join_table(:notes, :labels)
end
class Label < ActiveRecord::Base; end
class Note < ActiveRecord::Base
  has_and_belongs_to_many :labels do
    def names = map(&:name)
  end
end
note = Note.create!(title: "a")
note.labels << Label.create!(name: "x")
p Note.first.labels.names
#### bad in a condition (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:notes) { |t| t.string :title }
  create_table(:labels) { |t| t.string :name }
  create_join_table(:notes, :labels)
end
class Label < ActiveRecord::Base; end
class Note < ActiveRecord::Base
  has_and_belongs_to_many :labels if Label.respond_to?(:where)
end
note = Note.create!(title: "a")
note.labels << Label.create!(name: "x")
p Note.first.labels.map(&:name)
#### bad from outside (rails)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:notes) { |t| t.string :title }
  create_table(:labels) { |t| t.string :name }
  create_join_table(:notes, :labels)
end
class Label < ActiveRecord::Base; end
class Note < ActiveRecord::Base; end
Note.has_and_belongs_to_many :labels
note = Note.create!(title: "a")
note.labels << Label.create!(name: "x")
p Note.first.labels.map(&:name)
