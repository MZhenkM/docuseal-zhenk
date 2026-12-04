# frozen_string_literal: true

describe TemplateLanguages do
  let(:account) { create(:account, locale: 'es-ES') }

  def template_with(preferences)
    build(:template, account:, preferences:)
  end

  describe '.language_for / .locale_for' do
    it 'falls back to the account locale when the template has no language' do
      template = template_with({})

      expect(described_class.language_for(template, account)).to eq('es')
      expect(described_class.locale_for(template, account)).to eq('es-ES')
    end

    it 'uses the template language when valid' do
      template = template_with({ 'language' => 'en' })

      expect(described_class.language_for(template, account)).to eq('en')
      expect(described_class.locale_for(template, account)).to eq('en-US')
    end

    it 'ignores an unsupported template language' do
      template = template_with({ 'language' => 'fr' })

      expect(described_class.language_for(template, account)).to eq('es')
      expect(described_class.locale_for(template, account)).to eq('es-ES')
    end

    it 'maps any other account locale to en' do
      other = build(:account, locale: 'fr-FR')

      expect(described_class.language_for(nil, other)).to eq('en')
      expect(described_class.language_for(nil, build(:account, locale: 'en-US'))).to eq('en')
    end
  end

  describe '.find_email_config' do
    let!(:base) { create(:account_config, account:, key: 'submitter_invitation_email', value: { 'subject' => 'Hola' }) }

    it 'returns nil for the language config when the _en row is missing' do
      expect(described_class.find_email_config(account, 'submitter_invitation_email', 'en')).to eq([nil, base])
    end

    it 'returns the _en row when it exists' do
      en_row = create(:account_config, account:, key: 'submitter_invitation_email_en',
                                       value: { 'subject' => 'Hello' })

      expect(described_class.find_email_config(account, 'submitter_invitation_email', 'en')).to eq([en_row, base])
    end

    it 'returns the base config for both when lang is the account language' do
      expect(described_class.find_email_config(account, 'submitter_invitation_email', 'es')).to eq([base, base])
    end
  end

  describe '.locale_for_submitter' do
    let(:user) { create(:user, account:) }

    def submitter_for(preferences, metadata = {})
      template = create(:template, account:, author: user, preferences:)
      submission = create(:submission, :with_submitters, template:, created_by_user: user)

      submission.submitters.first.tap { |submitter| submitter.update!(metadata:) }
    end

    it 'keeps an explicit metadata lang' do
      expect(described_class.locale_for_submitter(submitter_for({ 'language' => 'en' }, { 'lang' => 'es-ES' })))
        .to eq('es-ES')
    end

    it 'uses the locale the signer saw the form in over the template and account' do
      submitter = submitter_for({ 'language' => 'es' })
      submitter.update!(preferences: submitter.preferences.merge('signing_locale' => 'en-GB'))

      expect(described_class.locale_for_submitter(submitter)).to eq('en-GB')
    end

    it 'falls back to the template locale' do
      expect(described_class.locale_for_submitter(submitter_for({ 'language' => 'en' }))).to eq('en-US')
    end

    it 'falls back to the account locale when the template has no language' do
      expect(described_class.locale_for_submitter(submitter_for({}))).to eq('es-ES')
    end
  end
end
