module Admin
  class ArticlesController < ResourcesController
    manages Article, "статьи", [
      [ :title, "заголовок", "text" ],
      [ :user_id, "автор", "User" ],
      [ :tag_list, "темы", "tags[]" ],
      [ :body, "текст статьи", "rich_text" ],
      [ :excerpt, "краткое описание", "textarea" ],
      [ :cover_url, "обложка (URL)", "text" ],
      [ :show_in_miniapp, "показывать в Mini App", "boolean" ]
    ]

    helper_method :publication_zone

    def update
      attributes = record_params
      if attributes.key?(:body) && @record.body_format == "html" && attributes[:body_format].in?([ nil, "html" ]) &&
          attributes[:body].in?([ @record.body, @record.body_for_display ])
        attributes.delete(:body)
      end
      @record.assign_attributes(attributes)
      persist_record(:save)
    end

    private

    def publication_zone
      Time.find_zone!("Moscow")
    end

    def persist_record(method)
      case params[:publication_action]
      when "publish"
        now = Time.current
        published_at = @record.published_at if @record.published? && @record.published_at && @record.published_at <= now
        @record.assign_attributes(published: true, published_at: published_at || now)
      when "draft"
        @record.assign_attributes(published: false, published_at: nil)
      when "schedule"
        date = scheduled_publication_at
        unless date && date > Time.current
          @record.errors.add(:base, "укажите будущую дату и время публикации по Москве")
          return render "admin/resources/form", status: :unprocessable_content
        end
        @record.assign_attributes(published: true, published_at: date)
      end
      super
    end

    def scheduled_publication_at
      publication_zone.iso8601(params.permit(:scheduled_publication_at)[:scheduled_publication_at].to_s)
    rescue ArgumentError
      nil
    end

    def require_admin!
      return if action_name == "preview" && current_user.editor?

      super
    end

    def resource_scope
      scope = super
      params[:tag].is_a?(String) && params[:tag].present? ? scope.tagged_with([ params[:tag] ]) : scope
    end

    def resource_filters
      super.merge(params.permit(:tag).slice(:tag).to_h.symbolize_keys)
    end

    def record_params
      super.merge(params.require(:article).permit(:body_format, :published, :published_at))
    end
  end
end
