const baseConfigs = require('./tailwind.config.js')

module.exports = {
  ...baseConfigs,
  daisyui: {
    themes: [
      {
        docuseal: {
          ...baseConfigs.daisyui.themes[0].docuseal,
          'color-scheme': 'dark',
          primary: '#2a2a27',
          'primary-content': '#f3f1ea',
          secondary: '#0ea5e9',
          accent: '#16a34a',
          neutral: '#f3f1ea',
          'neutral-content': '#0b0b0b',
          'base-100': '#141413',
          'base-200': '#1e1e1c',
          'base-300': '#2f2f2c',
          'base-content': '#f3f1ea'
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
