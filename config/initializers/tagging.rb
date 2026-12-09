# Topic choices arrive as arrays of complete names, including names containing punctuation.
class TopicListParser < ActsAsTaggableOn::DefaultParser
  def parse
    return ActsAsTaggableOn::TagList.new(*@tag_list) if @tag_list.is_a?(Array)

    super
  end
end

ActsAsTaggableOn.default_parser = TopicListParser
ActsAsTaggableOn.strict_case_match = true
