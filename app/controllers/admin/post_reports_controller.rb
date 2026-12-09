module Admin
  class PostReportsController < BaseController
    before_action :load_report, except: :index

    def index
      @reports = PostReport.includes(:reporter, post: :user).order(id: :desc)
    end

    def show
      @moderation_actions = @report.moderation_actions.order(:created_at, :id)
      @comments = @report.post.post_comments.includes(:user).order(:id)
    end

    def close
      review
    end

    def hide_post
      review(material: @report.post)
    end

    def hide_comment
      review(material: @report.post.post_comments.find(params[:comment_id]))
    end

    private

    def load_report
      @report = PostReport.find(params[:id])
    end

    def review(material: nil)
      reason = params.permit(:moderation_reason)[:moderation_reason].to_s.strip if material
      @report.review!(moderator: current_user, material: material, reason: reason)
      redirect_to admin_post_report_path(@report), notice: "решение сохранено.", status: :see_other
    rescue ActiveRecord::RecordInvalid => error
      redirect_to admin_post_report_path(@report), alert: error.record.errors.full_messages.to_sentence, status: :see_other
    end
  end
end
