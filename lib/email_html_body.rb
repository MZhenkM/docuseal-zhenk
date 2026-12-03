# frozen_string_literal: true

module EmailHtmlBody
  FULL_DOCUMENT_REGEXP = /\A\s*(<!doctype[^>]*>\s*)?<html/i

  module_function

  def full_document?(text)
    text.to_s.match?(FULL_DOCUMENT_REGEXP)
  end

  def render(text, submitter:, sig: nil)
    ReplaceEmailVariables.call(text, submitter:, sig:, html_escape: true)
  end

  def config_body(config)
    return nil unless config

    if config.value['body_type'] == 'html'
      config.value['html_body'].presence
    else
      config.value['body'].presence
    end
  end
end
