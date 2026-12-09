json.array! @steps do |step|
  program = step.admission_option.program
  json.due_on step.due_on
  json.step_name step.name
  json.route_id step.route_id
  json.university program.university, :id, :name, :admissions_url
  json.program program, :id, :name, :code
end
