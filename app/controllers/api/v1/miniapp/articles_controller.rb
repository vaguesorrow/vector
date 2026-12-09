module Api
  module V1
    module Miniapp
      class ArticlesController < ApplicationController
        before_action :set_public_headers
        rescue_from ActiveRecord::RecordNotFound, with: :article_not_found

        def index
          articles = Article.visible_in_miniapp.order(published_at: :desc, id: :desc)
          render json: articles.map { |article| article_summary(article) }
        end

        def show
          article = Article.visible_in_miniapp.find(params[:id])
          render json: article_summary(article).merge(body: article.body_for_display, body_format: article.body_format,
            source_path: article_path(article))
        end

        private

        def set_public_headers
          response.headers["Cache-Control"] = "no-store"
          response.headers["Vary"] = [ response.headers["Vary"], "Origin" ].compact.join(", ")
          origin = request.headers["Origin"]
          allowed_origin = ENV["MINIAPP_ORIGIN"]
          if allowed_origin.present? && origin == allowed_origin
            response.headers["Access-Control-Allow-Origin"] = allowed_origin
          end
        end

        def article_summary(article)
          {
            id: article.id,
            title: article.title,
            excerpt: helpers.article_announcement(article),
            cover_url: article.cover_url.presence
          }
        end

        def article_not_found
          render json: { error: "not_found" }, status: :not_found
        end
      end
    end
  end
end
