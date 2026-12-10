# frozen_string_literal: true

class GitcodeDiscussionComment < GitcodeBase

  include BaseEnrich

  def self.index_name
    'gitcode_discussion_comments'
  end

end
