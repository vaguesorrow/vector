class ExpandProfileAudienceStages < ActiveRecord::Migration[8.1]
  def change
    remove_check_constraint :profiles,
      "audience_stage IN ('school_student', 'applicant', 'first_year_student')",
      name: "profiles_audience_stage_values"
    add_check_constraint :profiles,
      "audience_stage IN ('school_student', 'applicant', 'first_year_student', 'parent', 'employee', 'uncategorized')",
      name: "profiles_audience_stage_values"
  end
end
