class OpencheckRaw < BaseMetric
  include BaseModelMetric

  # raw 回调保存使用专用短超时连接（默认 5 秒），
  # 不拖慢 /api/tpc_software_callback 的关键路径（metric 更新），
  def self.connection
    @connection ||= begin
      client = SearchFlip::HTTPClient.new
      client = client.basic_auth(
        user: ENV.fetch('OPENSEARCH_USER') { 'user' },
        pass: ENV.fetch('OPENSEARCH_PASS') { 'pass' }
      )
      client = client.timeout(ENV.fetch('OPENSEARCH_RAW_SAVE_TIMEOUT', 5).to_i)
      conn = SearchFlip::Connection.new(
        base_url: ENV.fetch('OPENSEARCH_URL') { 'http://localhost:9200' },
        http_client: client
      )
      conn.define_singleton_method(:version) { "7.10.2" }
      conn
    end
  end

  def self.index_name
    "opencheck_raw"
  end

  def self.mapping
    {
      properties: {
        id: { type: 'keyword' },
        status: { type: 'text' },
        grimoire_creation_date: { type: 'date' },
        project_url: {
          type: 'text',
          fields: {
            keyword: {
              type: 'keyword',
              ignore_above: 256
            }
          }
        },
        label:{type:"keyword"},
        command_result: {
          type: 'object',
          dynamic: 'false',
          properties: {}
        }
      }
    }
  end

  def self.ensure_index
    return if index_exists?
    create_index
    update_mapping
  rescue => e
    Rails.logger.error "[OpenSearch] Index operation error: #{e.class}: #{e.message}"
  end

  def self.save_opencheck_raw(command, command_result, project_url, version_number = nil)
    ensure_index


    document_hash = {
      project_url: project_url,
      label: project_url,
      grimoire_creation_date: Time.current.utc.iso8601,
      command: command,
      command_result: command_result,
      id: SecureRandom.uuid,
      status: "success"
    }
    document_hash[:version_number] = version_number if version_number.present?

    options = {
      index: index_name
    }
    document = OpenStruct.new(document_hash)

    index(document, options)
  end


end
