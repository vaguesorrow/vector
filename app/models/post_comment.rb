class PostComment < ApplicationRecord
  include PostVisibility

  belongs_to :post
  belongs_to :user
end
