json.array! @routes do |route|
  option = route.admission_option
  program = option.program
  completed_item_ids = route.admission_checklist_completions.map(&:admission_checklist_item_id).to_set

  json.id route.id
  json.university program.university, :id, :name, :admissions_url
  json.program program, :id, :name, :code
  json.admission_method option.admission_method, :id, :name
  json.admission_year option.admission_year
  json.conditions option.conditions

  json.steps option.admission_steps do |step|
    json.extract! step, :id, :name, :instruction, :position, :opens_on, :due_on, :source_url, :verified_on
    json.checklist_items step.admission_checklist_items do |item|
      json.extract! item, :id, :body, :position
      json.completed completed_item_ids.include?(item.id)
    end
  end
end
