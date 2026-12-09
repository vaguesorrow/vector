class AdmissionMethod < ApplicationRecord
  has_many :admission_options, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: true
end
