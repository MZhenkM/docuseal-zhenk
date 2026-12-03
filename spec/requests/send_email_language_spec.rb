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

  it 'keeps the custom message switch for a plain-text template' do
    template = create(:template, account:, author: user, preferences: { 'language' => 'es' })

    get "/templates/#{template.id}/submissions/new"

    expect(response).to have_http_status(:ok)
    expect(response.body).to match(/<input[^>]*name="[^"]*is_custom_message"/)
    expect(response.body).not_to include('Se usará la plantilla HTML')
  end
end
