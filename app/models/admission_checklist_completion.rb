class AdmissionChecklistCompletion < ApplicationRecord
  belongs_to :admission_route
  belongs_to :admission_checklist_item

  validates :admission_checklist_item_id, uniqueness: { scope: :admission_route_id }
  validate :item_belongs_to_route_option

  private

  def item_belongs_to_route_option
    return unless admission_route && admission_checklist_item
    return if admission_checklist_item.admission_step.admission_option == admission_route.admission_option

    errors.add(:admission_checklist_item, "must belong to the route's admission option")
  end
end
