class AdmissionStep < ApplicationRecord
  belongs_to :admission_option
  has_many :admission_checklist_items, -> { order(:position, :id) }, dependent: :destroy, inverse_of: :admission_step

  accepts_nested_attributes_for :admission_checklist_items, allow_destroy: true

  validates :name, :instruction, :source_url, :verified_on, presence: true
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :due_on, comparison: { greater_than_or_equal_to: :opens_on }, if: -> { opens_on && due_on }

  validate :keep_option_with_completions, on: :update

  private

  def keep_option_with_completions
    return unless will_save_change_to_admission_option_id?
    return unless AdmissionChecklistCompletion.joins(:admission_checklist_item)
      .exists?(admission_checklist_items: { admission_step_id: id })

    errors.add(:admission_option, "cannot change when checklist completions exist")
  end
end
