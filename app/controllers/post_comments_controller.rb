class PostCommentsController < CommunityController
  before_action :authenticate_user!
  before_action :require_unblocked_user!, only: %i[create update]
  before_action :load_post
  before_action :load_owned_comment, only: %i[edit update destroy]

  def create
    comment = current_user.post_comments.build(comment_params.merge(post: @post))
    if comment.save
      redirect_to @post, status: :see_other
    else
      redirect_to @post, alert: comment.errors.full_messages.to_sentence, status: :see_other
    end
  end

  def edit
  end

  def update
    if @comment.update(comment_params)
      redirect_to @post, status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @comment.remove_by_author!
    redirect_to @post, status: :see_other
  end

  private

  def load_post
    @post = Post.visible.find(params[:post_id])
  end

  def load_owned_comment
    @comment = current_user.post_comments.visible.where(post: @post).find(params[:id])
  end

  def comment_params
    params.require(:post_comment).permit(:body)
  end
end
