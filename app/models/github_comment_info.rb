# frozen_string_literal: true

class GithubCommentInfo < GithubBase

  include BaseEnrich

  def self.index_name
    'github-comment_info'
  end

end
