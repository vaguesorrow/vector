class CatalogController < ApplicationController
  before_action :authenticate_user!
  before_action -> { response.headers["Cache-Control"] = "no-store" }

  def index
    tag = params[:tag]
    redirect_to articles_path(tag: tag.is_a?(String) ? tag.presence : nil)
  end
end
