#### bad values
status = :open
case status
in :new | :open then puts 1
in Integer | nil
  puts 2
else puts 3
end
#### bad without an else
def size(x)
  case x
  in Integer then 1
  in String
    2
  end
end
p size(1), size("a")
begin
  size(:a)
rescue NoMatchingPatternError => e
  p e.message
end
#### bad keys
case { name: "a", size: 1 }
in { name: String => name } then puts name
end
#### bad rightward
{ name: "a" } => { name: }
puts name
#### bad a question
puts "yes" if (1 in Integer)
#### good when
case :open
when :new, :open then puts 1
else puts 3
end
