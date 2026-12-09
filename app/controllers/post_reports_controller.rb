class PostReportsController < CommunityController
  before_action :authenticate_user!
  before_action :require_unblocked_user!, only: :create

  def create
    post = Post.visible.find(params[:post_id])
    report = current_user.post_reports.open.find_or_create_by(post: post) do |record|
      record.reason = params.require(:post_report).permit(:reason)[:reason]
    end
    if report.persisted?
      redirect_to post, notice: "жалоба отправлена.", status: :see_other
    else
      redirect_to post, alert: report.errors.full_messages.to_sentence, status: :see_other
    end
  end
end
