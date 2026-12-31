# public/api.md is in Japanese, and browsers guess the encoding wrong without a charset.
Rack::Mime::MIME_TYPES[".md"] = "text/plain; charset=utf-8"
