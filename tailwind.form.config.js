const baseConfigs = require('./tailwind.config.js')

module.exports = {
  ...baseConfigs,
  daisyui: {
    themes: [
      {
        docuseal: {
          ...baseConfigs.daisyui.themes[0].docuseal,
          primary: '#dcd8ca',
          secondary: '#0ea5e9',
          accent: '#16a34a',
          neutral: '#0b0b0b',
          'base-100': '#f3f1ea',
          'base-200': '#e9e6db',
          'base-300': '#dcd8ca',
          'base-content': '#0b0b0b'
        }
      }
    ]
  },
  content: [
    './app/javascript/submission_form/**/*.vue',
    './app/views/submit_form/**/*.erb',
    './app/views/start_form/**/*.erb',
    './app/views/shared/_html_modal.html.erb',
    './app/views/shared/_button_title.html.erb',
    './app/views/shared/_attribution.html.erb',
    './app/views/shared/_zhenk_header.html.erb',
    './app/views/shared/_zhenk_footer.html.erb',
    './app/views/layouts/form.html.erb',
    './app/views/scripts/_autosize_field.html.erb',
    './app/views/send_submission_email/**/*.erb'
  ]
}
