# frozen_string_literal: true

RSpec.describe HtmlToPlainText do
  it 'drops head, title, style and script content from full documents' do
    html = '<!DOCTYPE html><html><head><title>T</title><style>body { margin:0 }</style></head>' \
           '<body><p>Hola</p><script>alert(1)</script></body></html>'

    text = described_class.call(html)

    expect(text).to include('Hola')
    expect(text).not_to include('margin')
    expect(text).not_to include('alert')
    expect(text).not_to include("T\n")
    expect(text).not_to start_with('T')
  end
end
