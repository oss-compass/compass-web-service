# frozen_string_literal: true

class GitcodeCommentInfo < GitcodeBase

  include BaseEnrich

  def self.index_name
    'gitcode-comment_info'
  end

end
