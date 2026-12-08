# frozen_string_literal: true

class GitcodePullActor < GitcodeBase

  include BaseEnrich

  def self.index_name
    'gitcode-pull_actor'
  end

end
