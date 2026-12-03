# frozen_string_literal: true

describe 'Submit form language' do
  let(:account) { create(:account, locale: 'es-ES') }
  let(:user) { create(:user, account:) }

  before do
    # No webpack build exists in the test environment.
    allow(Shakapacker.manifest).to receive_messages(lookup!: '/packs-test/app.js',
                                                    lookup_pack_with_chunks!: ['/packs-test/app.js'])
  end

  def build_submitter(preferences)
    template = create(:template, account:, author: user, preferences:)
    submission = create(:submission, :with_submitters, template:, created_by_user: user)

    submission.submitters.first
  end

  def language_of(body)
    body[/data-language="([^"]*)"/, 1]
  end

  it 'keeps the current behavior for a template without a language' do
    submitter = build_submitter({})

    get "/s/#{submitter.slug}", headers: { 'Accept-Language' => 'es' }

    expect(response).to have_http_status(:ok)
    expect(language_of(response.body)).to eq('es')
    expect(response.body).to include(I18n.t('powered_by', locale: 'es-ES'))
  end

  it 'renders in the template language when it is English' do
    submitter = build_submitter({ 'language' => 'en' })

    get "/s/#{submitter.slug}", headers: { 'Accept-Language' => 'es' }

    expect(response).to have_http_status(:ok)
    expect(language_of(response.body)).to eq('en')
    expect(response.body).to include(I18n.t('powered_by', locale: 'en-US'))
  end

  it 'lets the lang param override the template language' do
    submitter = build_submitter({ 'language' => 'en' })

    get "/s/#{submitter.slug}", params: { lang: 'es' }

    expect(response).to have_http_status(:ok)
    expect(language_of(response.body)).to eq('es')
    expect(response.body).to include(I18n.t('powered_by', locale: 'es-ES'))
  end
end
