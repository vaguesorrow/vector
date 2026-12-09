json.array! @options do |option|
  json.extract! option, :id, :admission_year, :conditions
  json.university option.program.university, :id, :name
  json.program option.program, :id, :name, :code
  json.admission_method option.admission_method, :id, :name
end
