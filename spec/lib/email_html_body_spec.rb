# frozen_string_literal: true

RSpec.describe EmailHtmlBody do
  describe '.full_document?' do
    it 'detects full documents' do
      expect(described_class.full_document?("<!DOCTYPE html>\n<html><body></body></html>")).to be(true)
      expect(described_class.full_document?("  <html lang='es'>")).to be(true)
    end

    it 'rejects other text' do
      expect(described_class.full_document?('Hola **x**')).to be(false)
      expect(described_class.full_document?(nil)).to be(false)
    end
  end

  describe '.render' do
    let(:account) { create(:account) }
    let(:user) { create(:user, account:) }
    let(:template) { create(:template, account:, author: user) }
    let(:submitter) { create(:submission, :with_submitters, template:, created_by_user: user).submitters.first }

    it 'keeps css intact and replaces the link' do
      html = described_class.render('<style>body { margin:0 }</style><a href="{{submitter.link}}">x</a>', submitter:)

      expect(html).to include('body { margin:0 }')
      expect(html).to match(/href="http/)
    end

    it 'escapes variable values' do
      submitter.update!(name: '<b>&"')

      expect(described_class.render('<p>{submitter.name}</p>', submitter:)).to include('&lt;b&gt;&amp;&quot;')
    end
  end

  describe '.config_body' do
    it 'returns html_body for html configs and body otherwise' do
      html = AccountConfig.new(value: { 'body_type' => 'html', 'html_body' => '<html>', 'body' => 'md' })
      md = AccountConfig.new(value: { 'html_body' => '<html>', 'body' => 'md' })

      expect(described_class.config_body(html)).to eq('<html>')
      expect(described_class.config_body(md)).to eq('md')
      expect(described_class.config_body(nil)).to be_nil
    end
  end
end
