class AdmissionOption < ApplicationRecord
  belongs_to :program
  belongs_to :admission_method
  has_many :admission_steps, -> { order(:position, :id) }, dependent: :destroy, inverse_of: :admission_option
  has_many :admission_routes, dependent: :restrict_with_error

  accepts_nested_attributes_for :admission_steps, allow_destroy: true
  scope :available, -> { where(archived_at: nil) }

  def save_route_for(user)
    with_lock { user.admission_routes.find_or_create_by(admission_option: self) }
  end

  validates :admission_year, numericality: { only_integer: true, greater_than: 0 }
  validate :keep_saved_route_identity, on: :update

  private

  def keep_saved_route_identity
    identity_fields = %w[program_id admission_method_id admission_year conditions]
    return if (changes_to_save.keys & identity_fields).empty? || !admission_routes.exists?

    errors.add(:base, "вариант уже сохранён пользователями. Для другой программы, способа, года или условий создайте новый вариант")
  end
end
