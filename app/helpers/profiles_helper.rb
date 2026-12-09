module ProfilesHelper
  AUDIENCE_STAGES = {
    "school_student" => "школьник",
    "applicant" => "абитуриент",
    "first_year_student" => "первокурсник",
    "parent" => "родитель",
    "employee" => "сотрудник",
    "uncategorized" => "без категории"
  }.freeze

  def profile_audience_stage(stage)
    AUDIENCE_STAGES.fetch(stage)
  end

  def profile_audience_stage_choices
    AUDIENCE_STAGES.invert.to_a
  end

  def profile_initials(name)
    name.split.first(2).map { |word| word[0] }.join.upcase
  end
end
