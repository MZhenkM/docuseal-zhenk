# frozen_string_literal: true

module TemplateLanguages
  LOCALES = { 'es' => 'es-ES', 'en' => 'en-US' }.freeze
  LABELS = { 'es' => 'Español', 'en' => 'English' }.freeze

  module_function

  def language_for(template, account)
    language = template&.preferences&.dig('language')

    return language if LOCALES.key?(language)

    account_language(account)
  end

  def locale_for(template, account)
    language = template&.preferences&.dig('language')

    return LOCALES[language] if LOCALES.key?(language)

    account.locale
  end

  def locale_for_submitter(submitter)
    submitter.metadata['lang'].presence ||
      submitter.preferences['signing_locale'].presence ||
      locale_for(submitter.submission&.template, submitter.account)
  end

  def find_email_config(account, base_key, lang)
    base_config = AccountConfigs.find_for_account(account, base_key)

    return [base_config, base_config] if lang == account_language(account)

    [AccountConfigs.find_for_account(account, "#{base_key}_en"), base_config]
  end

  def account_language(account)
    account.locale.to_s.start_with?('es') ? 'es' : 'en'
  end
end
