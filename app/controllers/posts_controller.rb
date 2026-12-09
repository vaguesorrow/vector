class PostsController < CommunityController
  before_action :authenticate_user!, except: %i[index show]
  before_action :require_unblocked_user!, only: %i[create update]
  before_action :load_owned_post, only: %i[edit update destroy]

  def index
    load_feed
    @post = Post.new
  end

  def show
    @post = Post.visible.find(params[:id])
    @comments = @post.post_comments.visible.includes(user: :profile).order(:id)
    @comment = PostComment.new
    return unless current_user

    @like = current_user.post_likes.find_by(post: @post)
    @save = current_user.saves.find_by(saveable: @post)
  end

  def create
    @post = current_user.posts.build(post_params)
    if @post.save
      redirect_to @post, status: :see_other
    else
      load_feed
      render :index, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @post.update(post_params)
      redirect_to @post, status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @post.remove_by_author!
    redirect_to posts_path, status: :see_other
  end

  private

  def load_feed
    @posts = Post.visible.includes(:tags, user: :profile).order(id: :desc)
    @posts = @posts.tagged_with([ params[:tag] ]) if params[:tag].is_a?(String) && params[:tag].present?
  end

  def load_owned_post
    @post = current_user.posts.visible.find(params[:id])
  end

  def post_params
    params.require(:post).permit(:body, tag_list: [])
  end
end
