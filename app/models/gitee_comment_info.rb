# frozen_string_literal: true

class GiteeCommentInfo < GiteeBase

  include BaseEnrich

  def self.index_name
    'gitee-comment_info'
  end

end
