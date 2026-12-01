# Rejects requests whose Content-Length exceeds Settings.server.request.max_body_size.
#
# The setting is read on each request, so a new value applies as soon as the
# worker reloads its settings (for example after add_settings_for_resource),
# without a restart.
#
# Puma sets CONTENT_LENGTH for chunked requests once the body is buffered, so
# those are covered too.
#
# Add to config/application.rb:
#
#     config.middleware.insert_before Rack::Runtime, RequestBodySizeLimitMiddleware
#
class RequestBodySizeLimitMiddleware
  def initialize(app)
    @app = app
  end

  def call(env)
    length = env["CONTENT_LENGTH"]&.to_i
    max    = Settings.server.request.max_body_size.to_i_with_method

    if length && length > max
      $log.warn("Rejected #{env["REQUEST_METHOD"]} #{env["PATH_INFO"]}: Content-Length #{length} exceeds server.request.max_body_size #{max}")
      return [413, {"content-type" => "text/plain"}, ["Payload Too Large"]]
    end

    @app.call(env)
  end
end
