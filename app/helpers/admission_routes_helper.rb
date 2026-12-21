module AdmissionRoutesHelper
  def admission_route_details_id(route, step)
    dom_id(route, "step_#{step&.id}_details")
  end

  def completed_admission_step?(step, completed_item_ids)
    items = step.admission_checklist_items
    items.any? && items.all? { |item| completed_item_ids.include?(item.id) }
  end

  def admission_conditions(option)
    [ option.admission_method.name, option.conditions.presence, option.admission_year ].compact.join(" · ")
  end
end
