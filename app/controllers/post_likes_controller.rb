class PostLikesController < CommunityController
  before_action :authenticate_user!
  before_action :require_unblocked_user!, only: :create

  def create
    post = Post.visible.find(params[:post_id])
    current_user.post_likes.create_or_find_by!(post: post)
    redirect_to post, status: :see_other
  end

  def destroy
    current_user.post_likes.where(post_id: params[:post_id]).delete_all
    post = Post.visible.find_by(id: params[:post_id])
    redirect_to(post || posts_path, status: :see_other)
  end
end
