class University < ApplicationRecord
  has_many :programs, dependent: :restrict_with_error

  validates :name, :admissions_url, presence: true
end
