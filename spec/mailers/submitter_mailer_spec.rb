# frozen_string_literal: true

RSpec.describe SubmitterMailer do
  let(:account) { create(:account, locale: 'es-ES') }
  let(:user) { create(:user, account:) }
  let(:language) { nil }
  let(:template) do
    create(:template, account:, author: user, only_field_types: %w[text signature]).tap do |t|
      if language
        t.preferences = t.preferences.merge('language' => language)
        t.save!
      end
    end
  end
  let(:submission) { create(:submission, :with_submitters, template:, created_by_user: user) }
  let(:submitter) { submission.submitters.first }

  def create_config(key, value)
    create(:account_config, account:, key:, value:)
  end

  def body_of(mail)
    (mail.html_part || mail).body.decoded
  end

  describe '#invitation_email' do
    context 'when the template has no language and there are no configs' do
      it 'keeps the stock subject and body in the account locale' do
        mail = described_class.invitation_email(submitter)

        expect(mail.subject).to eq(I18n.t(:you_are_invited_to_sign_a_document, locale: 'es-ES'))
        expect(body_of(mail)).to include(I18n.t(:hi_there, locale: 'es-ES'))
      end
    end

    context 'when the template language is en and there is no _en config' do
      let(:language) { 'en' }

      it 'uses the en-US locale' do
        mail = described_class.invitation_email(submitter)

        expect(mail.subject).to eq(I18n.t(:you_are_invited_to_sign_a_document, locale: 'en-US'))
        expect(body_of(mail)).to include(I18n.t(:hi_there, locale: 'en-US'))
      end
    end

    context 'when the template language is en and both configs exist' do
      let(:language) { 'en' }

      before do
        create_config('submitter_invitation_email', { 'subject' => 'Firma {template.name}', 'body' => 'Hola' })
        create_config('submitter_invitation_email_en', { 'subject' => 'Sign {template.name}', 'body' => 'Hello' })
      end

      it 'uses the _en config' do
        mail = described_class.invitation_email(submitter)

        expect(mail.subject).to start_with('Sign ')
        expect(body_of(mail)).to include('Hello')
        expect(body_of(mail)).not_to include('Hola')
      end
    end

    context 'when the _en config only has a subject' do
      let(:language) { 'en' }

      before do
        create_config('submitter_invitation_email', { 'subject' => 'Firma', 'body' => 'Hola' })
        create_config('submitter_invitation_email_en', { 'subject' => 'Sign it' })
      end

      it 'falls back to the default translated body, not the base body' do
        mail = described_class.invitation_email(submitter)

        expect(mail.subject).to eq('Sign it')
        expect(body_of(mail)).to include(I18n.t(:hi_there, locale: 'en-US'))
        expect(body_of(mail)).not_to include('Hola')
      end
    end
  end

  describe '#invitation_view_email' do
    let(:language) { 'en' }

    before do
      create_config('submitter_invitation_email_en', { 'subject' => 'Invitation en' })
    end

    it 'falls back to the _en invitation config' do
      mail = described_class.invitation_view_email(submitter)

      expect(mail.subject).to eq('Invitation en')
    end
  end

  describe '#documents_copy_email' do
    let(:language) { 'en' }

    before do
      create_config('submitter_documents_copy_email', { 'attach_documents' => false })
      create_config('submitter_documents_copy_email_en', { 'subject' => 'Your copy' })
    end

    it 'reads non-content options from the base config' do
      mail = described_class.documents_copy_email(submitter)

      expect(mail.subject).to eq('Your copy')
      expect(mail.attachments).to be_empty
    end
  end

  describe 'full HTML bodies' do
    let(:html) do
      '<!DOCTYPE html><html><head><style>body { margin:0 }</style></head>' \
        '<body><a href="{submitter.link}">Firmar</a></body></html>'
    end

    def expect_raw_html(mail)
      mail.deliver_now
      doc = (mail.html_part || mail).decoded

      expect(doc).to start_with('<!DOCTYPE html>').or start_with('<html')
      expect(doc).to include('body { margin:0 }')
      expect(doc).to match(%r{href="http[^"]*"})
      expect(doc).not_to include('Powered by')
      expect(doc).not_to include('DocuSeal')
      expect(mail.text_part).to be_present
      expect(mail.text_part.decoded).not_to include('margin:0')
    end

    it 'sends a config html_body as-is' do
      create_config('submitter_invitation_email', { 'subject' => 'Hola', 'body_type' => 'html', 'html_body' => html })

      expect_raw_html(described_class.invitation_email(submitter))
    end

    it 'sends template preference html as-is' do
      template.update!(preferences: template.preferences.merge('request_email_body' => html))

      expect_raw_html(described_class.invitation_email(submitter.reload))
    end

    it 'keeps markdown bodies on the layout path' do
      create_config('submitter_invitation_email', { 'subject' => 'Hola', 'body' => 'Hola **x**' })

      mail = described_class.invitation_email(submitter)

      expect(body_of(mail)).to include('<strong>x</strong>')
      expect(body_of(mail)).to include('DocuSeal').or include('docuseal')
    end
  end

  describe '#otp_verification_email' do
    let(:language) { 'en' }

    it 'uses the template locale when no locale is given' do
      mail = described_class.otp_verification_email(submitter)

      expect(mail.subject).to eq(I18n.t('email_verification', locale: 'en-US'))
    end
  end
end
