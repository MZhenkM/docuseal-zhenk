# frozen_string_literal: true

describe 'Template language selector' do
  let(:account) { create(:account) }
  let(:user) { create(:user, account:) }
  let(:template) { create(:template, account:, author: user) }

  before { sign_in(user) }

  describe 'POST /templates/:id/preferences' do
    it 'stores a supported language' do
      post "/templates/#{template.id}/preferences", params: { template: { preferences: { language: 'en' } } }

      expect(response).to have_http_status(:ok)
      expect(template.reload.preferences['language']).to eq('en')
    end

    it 'ignores an unsupported language' do
      post "/templates/#{template.id}/preferences", params: { template: { preferences: { language: 'fr' } } }

      expect(template.reload.preferences).not_to have_key('language')
    end
  end

  describe 'POST /templates' do
    it 'stores the chosen language on the new template' do
      post '/templates', params: { template: { name: 'Contrato' }, language: 'en' }

      expect(Template.find_by(name: 'Contrato').preferences['language']).to eq('en')
    end

    it 'does not set a language when none is given' do
      post '/templates', params: { template: { name: 'Otro' } }

      expect(Template.find_by(name: 'Otro').preferences).not_to have_key('language')
    end
  end
end
