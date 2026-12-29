ActiveRecord::Schema[8.1].define(version: 2026_12_01_000000) do
  create_table "notes", force: :cascade do |t|
    t.string "body", null: false
    t.json "data"
    t.text "tags"
    t.integer "stars", default: 0
  end
end
