# frozen_string_literal: true

# Invalid fields mark themselves with aria-invalid and render their own error line, so Rails must
# not wrap them in its div.
ActiveSupport.on_load(:action_view) do
  self.field_error_proc = ->(html_tag, _instance) { html_tag }
end
