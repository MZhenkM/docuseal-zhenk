# frozen_string_literal: true

describe 'Zhenk branding' do
  let(:account) { create(:account) }
  let(:user) { create(:user, account:) }

  before do
    # No webpack build exists in the test environment.
    allow(Shakapacker.manifest).to receive_messages(lookup!: '/packs-test/app.js',
                                                    lookup_pack_with_chunks!: ['/packs-test/app.js'])
    sign_in(user)
  end

  it 'renders the Zhenk title and meta on the dashboard' do
    get '/'
    follow_redirect! while response.redirect?

    title = response.body[%r{<title>(.*?)</title>}m, 1]

    expect(title).to include('Zhenk')
    expect(title).not_to include('DocuSeal')
    expect(response.body).to include('<meta property="og:site_name" content="Zhenk">')
    expect(response.body).not_to include('@docusealco')
  end

  it 'does not render the company logo upload section in personalization settings' do
    get '/settings/personalization'

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include(I18n.t('company_logo'))
  end
end
