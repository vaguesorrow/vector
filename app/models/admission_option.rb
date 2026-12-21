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
end
