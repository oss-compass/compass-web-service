module Mutations
  class BaseMutation < GraphQL::Schema::RelayClassicMutation
    argument_class Types::BaseArgument
    field_class Types::BaseField
    input_object_class Types::BaseInputObject
    object_class Types::BaseObject

    field :message, String, null: true, camelize: false
    field :errors, [Types::ErrorType],
          null: true,
          description: 'Errors encountered during execution of the mutation.'

    def login_required!(current_user)
      raise GraphQL::ExecutionError.new I18n.t('users.require_login') if current_user.blank?
    end

    def custom_analyze_rate_limit!(current_user)
      login_required!(current_user)
      key = "user:#{current_user.id}"
      period = Common::CUSTOM_ANALYZE_RATE_PERIOD
      limit = Common::CUSTOM_ANALYZE_RATE_LIMIT
      cache_key = "rate_limit:custom_analyze:#{key}:#{Time.now.to_i / period}"
      count = Rails.cache.fetch(cache_key, expires_in: period) { 0 }
      count += 1
      Rails.cache.write(cache_key, count, expires_in: period)
      return if count <= limit

      raise GraphQL::ExecutionError.new I18n.t('lab_models.reaching_daily_limit')
    end

    def validate_tpc!(current_user)
      login_required!(current_user)
      return if current_user&.is_tpc?
      raise GraphQL::ExecutionError.new I18n.t('users.forbidden')
    end

    def validate_admin!(current_user)
      login_required!(current_user)
      return if current_user&.is_admin?
      raise GraphQL::ExecutionError.new I18n.t('users.forbidden')
    end

    def validate_repo_admin!(current_user, label, level)
      login_required!(current_user)
      return if current_user&.is_admin?
      return if current_user&.has_privilege_to?(label, level)
      raise GraphQL::ExecutionError.new I18n.t('users.forbidden')
    end

  end
end
