class AdmissionRoute < ApplicationRecord
  belongs_to :user
  belongs_to :admission_option
  has_many :admission_checklist_completions, dependent: :destroy

  validates :admission_option_id, uniqueness: { scope: :user_id }
  validate :option_is_available, if: :will_save_change_to_admission_option_id?
  validate :keep_option_with_completions, on: :update

  private

  def option_is_available
    if admission_option&.archived_at?
      errors.add(:admission_option, "архивирован")
    end
  end

  def keep_option_with_completions
    if will_save_change_to_admission_option_id? && admission_checklist_completions.exists?
      errors.add(:admission_option, "cannot change when checklist completions exist")
    end
  end
end
