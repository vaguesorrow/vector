class AdmissionChecklistItem < ApplicationRecord
  belongs_to :admission_step
  has_many :admission_checklist_completions, dependent: :restrict_with_error

  validates :body, presence: true
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  validate :keep_step_with_completions, on: :update

  private

  def keep_step_with_completions
    if will_save_change_to_admission_step_id? && admission_checklist_completions.exists?
      errors.add(:admission_step, "cannot change when checklist completions exist")
    end
  end
end
