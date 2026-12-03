# frozen_string_literal: true

describe 'Personalization settings' do
  let(:account) { create(:account) }
  let(:user) { create(:user, account:) }

  before { sign_in(user) }

  describe 'POST /settings/personalization' do
    it 'creates the English row without touching the base config' do
      expect do
        post '/settings/personalization',
             params: { account_config: { key: 'submitter_invitation_email_en', value: { subject: 'Sign' } } }
      end.to change { account.account_configs.where(key: 'submitter_invitation_email_en').count }.by(1)

      expect(response).to have_http_status(:redirect)
      expect(account.account_configs.find_by(key: 'submitter_invitation_email')).to be_nil
      expect(account.account_configs.find_by(key: 'submitter_invitation_email_en').value).to eq('subject' => 'Sign')
    end

    it 'stores the HTML body and body type' do
      html = '<html><body><p>Hello</p></body></html>'

      post '/settings/personalization',
           params: { account_config: { key: 'submitter_invitation_email',
                                       value: { subject: 'S', body_type: 'html', html_body: html } } }

      value = account.account_configs.find_by(key: 'submitter_invitation_email').value

      expect(value).to include('body_type' => 'html', 'html_body' => html)
    end

    it 'accepts the other English keys' do
      %w[submitter_view_invitation_email_en submitter_documents_copy_email_en].each do |key|
        post '/settings/personalization', params: { account_config: { key:, value: { subject: 'X' } } }

        expect(account.account_configs.find_by(key:)).to be_present
      end
    end

    it 'rejects keys that are not allowed' do
      expect do
        post '/settings/personalization', params: { account_config: { key: 'foo_en', value: { subject: 'X' } } }
      end.to raise_error(PersonalizationSettingsController::InvalidKey)
    end
  end

  describe 'GET /settings/personalization' do
    it 'renders only the English tab for an English account' do
      allow(Shakapacker.manifest).to receive_messages(lookup!: '/packs-test/app.js',
                                                      lookup_pack_with_chunks!: ['/packs-test/app.js'])

      get '/settings/personalization'

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('English')
      expect(response.body).not_to include('Español')
    end

    context 'when the account language is Spanish' do
      let(:account) { create(:account, locale: 'es-ES') }

      it 'renders both language tabs, the English form saving to the _en key and no extra options' do
        allow(Shakapacker.manifest).to receive_messages(lookup!: '/packs-test/app.js',
                                                        lookup_pack_with_chunks!: ['/packs-test/app.js'])

        get '/settings/personalization'

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Español')
        expect(response.body).to include('value="submitter_invitation_email_en"')
        expect(response.body).to include('value="submitter_documents_copy_email_en"')
      end
    end

    it 'renders the HTML editor' do
      # No webpack build exists in the test environment.
      allow(Shakapacker.manifest).to receive_messages(lookup!: '/packs-test/app.js',
                                                      lookup_pack_with_chunks!: ['/packs-test/app.js'])

      get '/settings/personalization'

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('<email-editor')
      expect(response.body).to include('sandbox="allow-same-origin"')
    end
  end
end
