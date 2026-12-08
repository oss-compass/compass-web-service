# frozen_string_literal: true

class GitcodeIssueCloser < GitcodeBase

  include BaseEnrich

  def self.index_name
    'gitcode-issue_closer'
  end

end
