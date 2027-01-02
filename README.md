# rubocop-rubeam

RuboCop cops that find what an app has to change to run on [RuBEAM](https://github.com/sampokuokkanen/RuBEAM),
which compiles Ruby to the BEAM, and correct what they can.

The first ones matter most: that code runs on RuBEAM and gives another result, **without an error**, as two variables
never share an object there.

| Cop | What it finds | Corrects |
|---|---|---|
| `Rubeam/BlockCopy` | `rows.each { \|row\| row[:total] = 1 }`: the block changes a copy | `map!`, or `h[key]` for a Hash's values |
| `Rubeam/SharedReference` | `row = rows[key]; row[:n] += 1`, `rows << row; row[:n] = 1`: so does this | |
| `Rubeam/AttributeInPlace` | `post.body << "!"`, `user.settings["a"] = 1`: a record doesn't save it | `+=`, `merge` |
| `Rubeam/YieldedObject` | `def configure = yield(config)`: the block sets a copy | |
| `Rubeam/IoCopy` | `gz = Zlib::GzipWriter.new(io); …; io.string`: it's empty | |
| `Rubeam/SingletonModule` | `s = Settings.instance; s.theme = 1`, `s.names << 1`: the variable has a copy | |

This raises, or doesn't compile:

| Cop | What it finds | Corrects |
|---|---|---|
| `Rubeam/ClosureState` | a lambda, a proc or a thread that changes a variable around it | |
| `Rubeam/MethodInBlock` | `def` in a block, in another `def`, or of one object | |
| `Rubeam/ClassAtRunTime` | `Struct.new`, `Class.new` that aren't a constant's | |
| `Rubeam/GlobalVariable` | `$redis`, `$!` | |
| `Rubeam/UnsupportedSyntax` | `END { }`, `DATA`, the flip-flop, `\|x; y\|`, `self.class::NAMES << 1` | `at_exit` |
| `Rubeam/UnsupportedMethod` | `eval`, `Open3`, `Enumerator.new`, fibers, `srand`, `refine` of a method that's there or with more than `def`s, `extending { }`, `URI.open`, new keys and certificates, … | |
| `Rubeam/HasAndBelongsToMany` | `has_and_belongs_to_many` in a loop, a condition or a block, or with a computed name | |
| `Rubeam/MigrationVersion` | `ActiveRecord::Migration[6.1]`: 7.1 is the oldest that runs | |
| `Rubeam/GemSupport` | in the Gemfile, gems that don't run: `pg`, `falcon`, … | |

## Setup

```ruby
# Gemfile
# (not on rubygems.org yet)
gem "rubocop-rubeam", github: "sampokuokkanen/rubocop-rubeam", group: :development, require: false
```

```yaml
# .rubocop.yml
plugins:
  - rubocop-rubeam
```

```sh
bundle exec rubocop --only Rubeam        # what there is
bundle exec rubocop --only Rubeam -a     # with the safe corrections
bundle exec rubocop --only Rubeam -A     # and the unsafe: read the diff
```

`test/` and `spec/` are left out, as tests run with CRuby. The corrected code does the same on CRuby, so an app can
change before it moves.

## What they can't know

RuboCop reads one file at a time and knows no types.

- A change in a method that was given an element (`add(groups[:a], 1)`), or in an object that another one keeps, isn't
  found. Nor is one that a method of a Singleton's makes (`s = Settings.instance; s.add(1)`), or a call on what a
  changing method returned (`builder.add(1).add(2)`).
- `row[:x] = 1` on a record in an Array is reported if nothing saves it there, though records are shared.
  `# rubocop:disable` it.
- A gem's own code isn't read, nor are templates.
- `AttributeInPlace` takes a column's name for the column whatever the object is, and reads the names from
  `db/schema.rb`.

RuBEAM's [Not yet](https://github.com/sampokuokkanen/RuBEAM/blob/main/docs/limits.md) has all the differences.

## Tests

Each cop's `test/examples/<cop>.rb` has small programs, bad and good. `rake` checks what's reported. With RuBEAM, it also
runs each one: a bad one has to give something else there than on CRuby, a good or a corrected one the same.

```sh
rake
RUBEAM=../RuBEAM/rubeam RAILS=<a Rails checkout> rake
```
