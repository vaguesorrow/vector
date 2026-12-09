module ArticlesHelper
  def article_announcement(article)
    source = article.excerpt.presence || article.body
    source = source.gsub(/^ {0,3}[#]{1,6}[ \t]+/, "") if article.excerpt.blank? && article.body_format == "markdown"
    plain_text = Nokogiri::HTML5.fragment(strip_tags(source)).text.squish
    truncate(plain_text, length: 160, separator: " ")
  end
end
