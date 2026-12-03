# frozen_string_literal: true

describe 'Send email form language protection' do
  let(:account) { create(:account, locale: 'es-ES') }
  let(:user) { create(:user, account:) }

  before do
    sign_in(user)
    allow(Accounts).to receive(:can_send_emails?).and_return(true)
    # No webpack build exists in the test environment.
    allow(Shakapacker.manifest).to receive_messages(lookup!: '/packs-test/app.js',
                                                    lookup_pack_with_chunks!: ['/packs-test/app.js'])
  end

  it 'hides the custom message switch when the template language config is HTML' do
    template = create(:template, account:, author: user, preferences: { 'language' => 'en' })
    create(:account_config, account:, key: 'submitter_invitation_email_en',
                            value: { 'subject' => 'S', 'body_type' => 'html',
                                     'html_body' => '<html><body><p>Hi</p></body></html>' })

    get "/templates/#{template.id}/submissions/new"

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to match(/<input[^>]*name="[^"]*is_custom_message"/)
    expect(response.body).to include('Se usará la plantilla HTML (English)')
  end

  it 'keeps the custom message switch when the template has its own plain body' do
    template = create(:template, account:, author: user,
                                 preferences: { 'language' => 'en', 'request_email_body' => 'Hola plantilla' })
    create(:account_config, account:, key: 'submitter_invitation_email_en',
                            value: { 'subject' => 'S', 'body_type' => 'html',
                                     'html_body' => '<html><body><p>Hi</p></body></html>' })

    get "/templates/#{template.id}/submissions/new"

    expect(response.body).to match(/<input[^>]*name="[^"]*is_custom_message"/)
    expect(response.body).not_to include('Se usará la plantilla HTML')
  end

  it 'keeps the custom message switch for a plain-text template' do
    template = create(:template, account:, author: user, preferences: { 'language' => 'es' })

    get "/templates/#{template.id}/submissions/new"

    expect(response).to have_http_status(:ok)
    expect(response.body).to match(/<input[^>]*name="[^"]*is_custom_message"/)
    expect(response.body).not_to include('Se usará la plantilla HTML')
  end

  context 'when an English template has no English config row' do
    let(:template) { create(:template, account:, author: user, preferences: { 'language' => 'en' }) }

    it 'ignores an HTML base config and keeps the custom message switch' do
      create(:account_config, account:, key: 'submitter_invitation_email',
                              value: { 'subject' => 'S', 'body_type' => 'html',
                                       'html_body' => '<html><body><p>Hi</p></body></html>' })

      get "/templates/#{template.id}/submissions/new"

      expect(response.body).to match(/<input[^>]*name="[^"]*is_custom_message"/)
      expect(response.body).not_to include('Se usará la plantilla HTML')
    end

    it 'prefills the English defaults instead of the base config' do
      create(:account_config, account:, key: 'submitter_invitation_email',
                              value: { 'subject' => 'Asunto base', 'body' => 'Hola base' })

      get "/templates/#{template.id}/submissions/new"

      expect(response.body).not_to include('Hola base')
      expect(response.body).not_to include('Asunto base')
      expect(response.body).to include(
        CGI.escapeHTML(I18n.t(:you_are_invited_to_sign_a_document, locale: 'en-US'))
      )
    end
  end

  context 'when a Spanish template is used on an English account' do
    let(:account) { create(:account, locale: 'en-US') }

    it 'renders the send dialog without errors' do
      template = create(:template, account:, author: user, preferences: { 'language' => 'es' })

      get "/templates/#{template.id}/submissions/new"

      expect(response).to have_http_status(:ok)
    end
  end
end
