# frozen_string_literal: true

describe Submissions::GenerateAuditTrail do
  let(:account) { create(:account, locale: 'es-ES') }
  let(:user) { create(:user, account:) }

  before do
    create(:encrypted_config, key: EncryptedConfig::ESIGN_CERTS_KEY,
                              value: GenerateCertificate.call.transform_values(&:to_pem))
  end

  def completed_submission(signing_locale)
    template = create(:template, account:, author: user, only_field_types: %w[text])
    submission = create(:submission, :with_submitters, template:, created_by_user: user)
    submitter = submission.submitters.first

    submitter.update!(completed_at: Time.current, preferences: { 'signing_locale' => signing_locale }.compact)
    create(:submission_event, submission:, submitter:, event_type: 'complete_form')

    submission.reload
  end

  def audit_text(submission)
    described_class.call(submission)

    data = submission.reload.audit_trail.download

    Pdfium::Document.open_bytes(data) do |doc|
      Array.new(doc.page_count) { |i| doc.get_page(i).text }.join("\n")
    end
  end

  it 'is generated in the language the signer saw the form in' do
    text = audit_text(completed_submission('en'))

    expect(text).to include(I18n.t('audit_log', locale: :en))
    expect(text).to include(I18n.t('event_log', locale: :en))
    expect(text).not_to include(I18n.t('audit_log', locale: :es))
  end

  it 'falls back to the account language' do
    text = audit_text(completed_submission(nil))

    expect(text).to include(I18n.t('audit_log', locale: :es))
  end

  it 'is branded as Zhenk' do
    text = audit_text(completed_submission('en'))

    expect(text).to include('Zhenk')
    expect(text).not_to include('DocuSeal')
  end
end
