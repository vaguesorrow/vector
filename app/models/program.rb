class Program < ApplicationRecord
  belongs_to :university
  has_many :admission_options, dependent: :restrict_with_error

  validates :name, presence: true
  validate :keep_saved_routes_in_university, if: :will_save_change_to_university_id?, on: :update

  private

  def keep_saved_routes_in_university
    return unless admission_options.joins(:admission_routes).exists?

    errors.add(:university, "нельзя изменить, пока есть сохранённые маршруты по программе")
  end
end
