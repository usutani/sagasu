# Errors are listed at the top of the form, so fields don't need Rails' wrapper div.
Rails.application.config.action_view.field_error_proc = ->(html, _instance) { html }
