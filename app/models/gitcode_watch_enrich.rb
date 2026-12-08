# frozen_string_literal: true

class GitcodeWatchEnrich < GitcodeBase

  include BaseEnrich

  def self.index_name
    'gitcode-watch_enriched'
  end

  def self.platform_type
    'gitcode'
  end

end
