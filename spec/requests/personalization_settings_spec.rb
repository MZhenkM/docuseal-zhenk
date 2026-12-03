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
      html = '<html><body><a href="{submitter.link}">Hello</a></body></html>'

      post '/settings/personalization',
           params: { account_config: { key: 'submitter_invitation_email',
                                       value: { subject: 'S', body_type: 'html', html_body: html } } }

      value = account.account_configs.find_by(key: 'submitter_invitation_email').value

      expect(value).to include('body_type' => 'html', 'html_body' => html)
    end

    it 'rejects an HTML body that is not a full document' do
      expect do
        post '/settings/personalization',
             params: { account_config: { key: 'submitter_documents_copy_email',
                                         value: { subject: 'S', body_type: 'html', html_body: '<p>Hi</p>' } } }
      end.not_to(change { account.account_configs.count })

      expect(response).to have_http_status(:redirect)
      expect(flash[:alert]).to include('<html>')
    end

    it 'rejects an invitation HTML body without a signing link' do
      %w[submitter_invitation_email submitter_invitation_email_en submitter_view_invitation_email_en].each do |key|
        post '/settings/personalization',
             params: { account_config: { key:,
                                         value: { body_type: 'html', html_body: '<html><body>Hi</body></html>' } } }

        expect(account.account_configs.find_by(key:)).to be_nil
        expect(flash[:alert]).to include('{submitter.link}')
      end
    end

    it 'accepts an invitation HTML body with a signing link variable' do
      html = '<html><body><a href="{{submission.link}}">Sign</a></body></html>'

      post '/settings/personalization',
           params: { account_config: { key: 'submitter_invitation_email_en',
                                       value: { body_type: 'html', html_body: html } } }

      expect(account.account_configs.find_by(key: 'submitter_invitation_email_en').value['html_body']).to eq(html)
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
    before do
      # No webpack build exists in the test environment.
      allow(Shakapacker.manifest).to receive_messages(lookup!: '/packs-test/app.js',
                                                      lookup_pack_with_chunks!: ['/packs-test/app.js'])
    end

    it 'renders only the English tab for an English account' do
      get '/settings/personalization'

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('English')
      expect(response.body).not_to include('Español')
    end

    context 'when the account language is Spanish' do
      let(:account) { create(:account, locale: 'es-ES') }

      it 'renders both language tabs, the English form saving to the _en key and no extra options' do
        get '/settings/personalization'

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Español')
        expect(response.body).to include('value="submitter_invitation_email_en"')
        expect(response.body).to include('value="submitter_documents_copy_email_en"')

        doc = Nokogiri::HTML(response.body)
        en_form = doc.at_css('input[value="submitter_documents_copy_email_en"]').ancestors('form').first
        base_form = doc.at_css('input[value="submitter_documents_copy_email"]').ancestors('form').first

        expect(en_form.to_html).not_to include('attach_documents')
        expect(base_form.to_html).to include('attach_documents')
      end
    end

    it 'renders the HTML editor' do
      get '/settings/personalization'

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('<email-editor')
      expect(response.body).to include('sandbox="allow-same-origin"')
    end

    it 'keeps the body type radios as siblings of their tab labels so peer-checked styling works' do
      get '/settings/personalization'

      field = Nokogiri::HTML(response.body).at_css('input[type=radio][name$="[body_type]"]').parent
      kinds = field.element_children.map { |e| [e.name, e['type']] }

      expect(kinds.first(2)).to eq([%w[input radio], %w[input radio]])
      expect(field.css('> label.tab').size).to eq(2)
      expect(field.css('> label.tab').pluck('class').join).to include('peer-checked/markdown:tab-active',
                                                                      'peer-checked/html:tab-active')
      expect(field.css('> input[type=radio]').pluck('class').join).to include('peer/markdown', 'peer/html')
    end
  end
end
