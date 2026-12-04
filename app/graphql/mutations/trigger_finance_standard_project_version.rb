# frozen_string_literal: true

module Mutations
  class TriggerFinanceStandardProjectVersion < BaseMutation
    include Common

    field :status, String

    argument :datasets, [Input::ProjectVersionTypeInput], required: true, description: 'the collection of the repositories'

    def resolve(
      datasets: nil
    )
      current_user = context[:current_user]
      custom_analyze_rate_limit!(current_user)

      status = nil
      projects = get_projects(datasets)

      model = LabModel.find_by(id: 298)
      version = LabModelVersion.find_by(id: 358)
      projects.each do |project|
        status = CustomAnalyzeProjectVersionServer.new(
          user: current_user,
          model: model,
          version: version,
          project: project[:label],
          version_number: project[:version_number],
          level: 'repo'
        ).execute
      end
      status
    rescue GraphQL::ExecutionError
      raise
    rescue => ex
      raise GraphQL::ExecutionError.new I18n.t('lab_models.create_failed', reason: ex.message)
    end

    def get_projects(new_datasets)
      filtered_rows = new_datasets.map do |row|
        label = ShortenedLabel.normalize_label(row.label)
        normalized = strict_normalize_repo_url(label)
        raise GraphQL::ExecutionError, I18n.t('tpc.software_code_url_invalid') if normalized.blank?

        version_number = row.version_number
        if version_number.present? && !safe_version_number?(version_number)
          raise GraphQL::ExecutionError, I18n.t('tpc.software_code_url_invalid')
        end

        row.to_h.merge(label: normalized, version_number: version_number)
      end

      raise ValidateFailed.new(I18n.t('lab_models.invalid_dataset')) if filtered_rows.blank?

      filtered_rows
    end
  end
end
