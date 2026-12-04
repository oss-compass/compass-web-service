module Common
  ORG_DIR = 'communities'
  SINGLE_DIR = 'single-repositories'
  COLLECTION_DIR = 'collections'
  EXPORT_CACHE_TTL = 3.day
  EXPORT_TASK_QUEUE = 'export_task_v1'
  SUBSCRIPTION_QUEUE = 'subscriptions_update_v1'
  HOOK_PASS = ENV.fetch('HOOK_PASS') { 'password' }
  PROXY = ENV.fetch('PROXY') { 'http://localhost:10807' }
  HOST = ENV.fetch('DEFAULT_HOST') { 'http://localhost:3000' }
  CELERY_SERVER = ENV.fetch('CELERY_SERVER') { 'http://localhost:8000' }
  ECHARTS_SERVER = ENV.fetch('ECHARTS_SERVER') { 'http://localhost:8084' }
  ECHARTS_TPC_SERVER = ENV.fetch('ECHARTS_TPC_SERVER') { 'http://localhost:8766' }
  SUPPORT_DOMAINS = ['gitee.com', 'github.com', 'raw.githubusercontent.com','gitcode.com']
  SUPPORT_DOMAIN_NAMES = ['gitee', 'github','gitcode']
  # Worker 侧会把 version 拼进 git --branch；只允许常见 tag/branch 字符。
  SAFE_VERSION_NUMBER = /\A[A-Za-z0-9][A-Za-z0-9._\/-]*\z/
  CUSTOM_ANALYZE_RATE_LIMIT = ENV.fetch('CUSTOM_ANALYZE_RATE_LIMIT', '60').to_i
  CUSTOM_ANALYZE_RATE_PERIOD = ENV.fetch('CUSTOM_ANALYZE_RATE_PERIOD', '3600').to_i
  BOT_NAME = ENV.fetch('BOT_NAME') { 'compass-bot' }
  BOT_EMAIL = ENV.fetch('BOT_EMAIL') { 'compass-bot@gitee.com' }
  GITEE_REPO = ENV.fetch('GITEE_WORKFLOW_REPO')
  GITHUB_REPO = ENV.fetch('GITHUB_WORKFLOW_REPO')
  META_REPO = ENV.fetch('WORKFLOW_REPO_NAME') { 'compass-projects-information' }
  ADMIN_WEB_TOKEN = ENV.fetch('ADMIN_WEB_TOKEN')
  ADMIN_SLACK_WEBHOOK = ENV.fetch('ADMIN_SLACK_WEBBHOOK') { nil }
  SAFELIST_IPS = (ENV.fetch('SAFELIST_IPS') { '' })&.split(',')
  RESTRICTED_LABEL_LIST = (ENV.fetch('RESTRICTED_LABEL_LIST') { '' })&.split(',')
  RESTRICTED_LABEL_VIEWERS = (ENV.fetch('RESTRICTED_LABEL_VIEWERS') { '' })&.split(',')

  Faraday.ignore_env_proxy = true

  def extract_domain(url)
    Addressable::URI.parse(url)&.normalized_host
  end

  def safe_version_number?(value)
    value.present? && value.match?(SAFE_VERSION_NUMBER) && !value.include?('..')
  end

  # 入队前强制规范化仓库 URL（复用 TPC 白名单）；非法输入返回 nil。
  def strict_normalize_repo_url(url)
    TpcSoftwareMetricServer.normalize_repo_url(url)
  rescue GraphQL::ExecutionError, Addressable::URI::InvalidURIError, TypeError
    nil
  end

  # GraphQL/内部触发自定义分析的简易限流（按用户或任意 key）。
  def check_custom_analyze_rate_limit!(owner_key, limit: CUSTOM_ANALYZE_RATE_LIMIT, period: CUSTOM_ANALYZE_RATE_PERIOD)
    key = "rate_limit:custom_analyze:#{owner_key}:#{Time.now.to_i / period}"
    count = Rails.cache.fetch(key, expires_in: period) { 0 }
    count += 1
    Rails.cache.write(key, count, expires_in: period)
    return if count <= limit

    raise GraphQL::ExecutionError, I18n.t('lab_models.reaching_daily_limit')
  end

  def quote_mark(message)
    <<~HEREDOC
    ```
    #{message}
    ```
    HEREDOC
  end

  def gitee_agent?(agent)
    agent == 'git-oschina-hook'
  end

  def owner(agent)
    (gitee_agent?(agent) ? GITEE_REPO : GITHUB_REPO).split('/')[-2]
  end

  def repo(agent)
    (gitee_agent?(agent) ? GITEE_REPO : GITHUB_REPO).split('/')[-1]
  end

  def generate_yml_url(agent, branch, path)
    if gitee_agent?(agent)
      "#{GITEE_REPO}/raw/#{branch}/#{path}"
    else
      "#{GITHUB_REPO.sub('github.com', 'raw.githubusercontent.com')}/#{branch}/#{path}"
    end
  end

  def each_patch_with_action(diff_url, &action)
    req = { method: :get, url: diff_url }
    req[:proxy] = PROXY unless extract_domain(diff_url).start_with?('gitee')
    diff = RestClient::Request.new(req).execute.body
    patches = GitDiffParser.parse(diff)
    patches.each do |patch|
      action.call(patch)
    end
  end

  def analyze_or_submit_yaml_file(analyzer, user_agent, branch, path, extra={})

    yaml_url = generate_yml_url(user_agent, branch, path)
    is_org = extra[:is_org] || false
    pr_number = extra[:pr_number]
    only_validate = extra[:only_validate]

    base_config = {
      callback: {
        hook_url: "#{HOST}/api/hook",
        params: { pr_number: pr_number }
      }
    }
    params =
      if is_org
        base_config.merge(yaml_url: yaml_url)
      else
        req = { method: :get, url: yaml_url }
        req[:proxy] = PROXY unless extract_domain(yaml_url).start_with?('gitee')
        yaml = YAML.safe_load(RestClient::Request.new(req).execute.body)
        base_config.merge(repo_url: yaml['resource_types']['repo_urls'], developers: yaml['developers'] || {})
      end
    ActiveRecord::Base.connection_pool.with_connection do
      analyzer.new(params).execute(only_validate: only_validate).merge(path: path)
    end
  rescue => ex
    { status: nil, message: ex.message, url: yaml_url }
  end

  def system_slack_notify(agent, pr_number, message)
    if ADMIN_SLACK_WEBHOOK.present?
      source = gitee_agent?(agent) ? GITEE_REPO : GITHUB_REPO
      body = {
        source: source,
        pr_number: pr_number,
        message: message
      }
      resp =
        Faraday.post(
          ADMIN_SLACK_WEBHOOK,
          { text: YAML.dump(body) }.to_json,
          { 'Content-Type' => 'application/json' }
        )
      Rails.logger.info(resp.body)
    end
  rescue => ex
    Rails.logger.error("Failed to notify system slack, #{ex.class}: #{ex.message}")
  end
end
