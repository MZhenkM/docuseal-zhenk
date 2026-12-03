# frozen_string_literal: true

class PersonalizationSettingsController < ApplicationController
  ALLOWED_KEYS = [
    AccountConfig::FORM_COMPLETED_BUTTON_KEY,
    AccountConfig::SUBMITTER_INVITATION_EMAIL_KEY,
    AccountConfig::SUBMITTER_INVITATION_REMINDER_EMAIL_KEY,
    AccountConfig::SUBMITTER_DOCUMENTS_COPY_EMAIL_KEY,
    "#{AccountConfig::SUBMITTER_INVITATION_EMAIL_KEY}_en",
    "#{AccountConfig::SUBMITTER_VIEW_INVITATION_EMAIL_KEY}_en",
    "#{AccountConfig::SUBMITTER_DOCUMENTS_COPY_EMAIL_KEY}_en",
    AccountConfig::SUBMITTER_COMPLETED_EMAIL_KEY,
    AccountConfig::FORM_COMPLETED_MESSAGE_KEY,
    *(Docuseal.multitenant? ? [] : [AccountConfig::POLICY_LINKS_KEY])
  ].freeze

  InvalidKey = Class.new(StandardError)

  before_action :load_and_authorize_account_config, only: :create

  def show
    authorize!(:read, AccountConfig)
  end

  INVITATION_KEYS = [
    AccountConfig::SUBMITTER_INVITATION_EMAIL_KEY,
    AccountConfig::SUBMITTER_VIEW_INVITATION_EMAIL_KEY
  ].flat_map { |k| [k, "#{k}_en"] }.freeze

  SIGNING_LINK_REGEXPS = [
    ReplaceEmailVariables::SUBMITTER_LINK,
    ReplaceEmailVariables::SUBMITTER_ID,
    ReplaceEmailVariables::SUBMITTER_SLUG,
    ReplaceEmailVariables::SUBMISSION_LINK
  ].freeze

  def create
    if (error = html_body_error)
      return redirect_back(fallback_location: settings_personalization_path, alert: error)
    end

    if @account_config.value.is_a?(Hash)
      @account_config.value = @account_config.value.reject do |_, v|
        v.blank? && v != false
      end
    end

    if @account_config.value != false && @account_config.value.blank?
      @account_config.destroy!
    else
      @account_config.save!
    end

    redirect_back(fallback_location: settings_personalization_path, notice: I18n.t('settings_have_been_saved'))
  end

  private

  def html_body_error
    value = @account_config.value

    return unless value.is_a?(Hash) && value['body_type'] == 'html' && value['html_body'].present?

    html = value['html_body']

    if !EmailHtmlBody.full_document?(html)
      'El cuerpo HTML debe ser un documento completo que empiece con la etiqueta <html>. / ' \
        'The HTML body must be a full document starting with the <html> tag.'
    elsif INVITATION_KEYS.include?(@account_config.key) && SIGNING_LINK_REGEXPS.none? { |re| html.match?(re) }
      'El cuerpo HTML de la invitación debe incluir el enlace {submitter.link}. / ' \
        'The invitation HTML body must include the {submitter.link} link.'
    end
  end

  def load_and_authorize_account_config
    @account_config =
      current_account.account_configs.find_or_initialize_by(key: account_config_params[:key])

    @account_config.assign_attributes(account_config_params)

    authorize!(:create, @account_config)

    raise InvalidKey unless ALLOWED_KEYS.include?(@account_config.key)

    @account_config
  end

  def account_config_params
    attrs = params.require(:account_config).permit(:key, :value, { value: {} }, { value: [] })

    return attrs if attrs[:value].is_a?(String)

    attrs[:value]&.transform_values! do |value|
      if value.in?(%w[true false])
        value == 'true'
      else
        value
      end
    end

    attrs
  end
end
