# frozen_string_literal: true

class GitcodeDiscussion < GitcodeBase

  include BaseEnrich

  def self.index_name
    'gitcode_discussions'
  end

end
