class CommunityController < ApplicationController
  private

  def require_unblocked_user!
    head :forbidden if current_user.blocked?
  end
end
