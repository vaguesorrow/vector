class CommentReactionsController < ApplicationController
  before_action :authenticate_user!
  before_action :load_comment

  def update
    return head :forbidden if current_user.blocked?
    return head :unprocessable_content unless CommentReaction.kinds.key?(params[:kind])

    CommentReaction.upsert({ comment_id: @comment.id, user_id: current_user.id, kind: params[:kind] },
      unique_by: %i[comment_id user_id], update_only: :kind)
    redirect_to article_path(@article, anchor: helpers.dom_id(@comment)), status: :see_other
  end

  def destroy
    current_user.comment_reactions.where(comment: @comment).delete_all
    redirect_to article_path(@article, anchor: helpers.dom_id(@comment)), status: :see_other
  end

  private

  def load_comment
    @article = Article.publicly_visible.find(params[:article_id])
    @comment = @article.comments.find(params[:comment_id])
  end
end
