RSpec.describe RequestBodySizeLimitMiddleware do
  let(:app)        { ->(_env) { [200, {}, ["ok"]] } }
  let(:middleware) { described_class.new(app) }
  let(:max)        { 1.kilobyte }

  it "defaults to 20 MB" do
    expect(Settings.server.request.max_body_size.to_i_with_method).to eq(20.megabytes)
  end

  context "with a stubbed limit" do
    before { stub_settings(:server => {:request => {:max_body_size => max}}) }

    def call(content_length)
      env = {"REQUEST_METHOD" => "POST", "PATH_INFO" => "/api/vms"}
      env["CONTENT_LENGTH"] = content_length unless content_length.nil?
      middleware.call(env)
    end

    it "passes a request at the limit" do
      expect(call(max.to_s).first).to eq(200)
    end

    it "passes a request below the limit" do
      expect(call("10").first).to eq(200)
    end

    it "passes a request with no Content-Length" do
      expect(call(nil).first).to eq(200)
    end

    it "passes a request with an empty Content-Length" do
      expect(call("").first).to eq(200)
    end

    it "rejects a request over the limit without calling the app" do
      expect(app).not_to receive(:call)

      status, headers, body = call((max + 1).to_s)

      expect(status).to eq(413)
      expect(headers["content-type"]).to eq("text/plain")
      expect(body.join).to eq("Payload Too Large")
    end

    it "logs the rejection" do
      expect($log).to receive(:warn).with(/Rejected POST \/api\/vms: Content-Length #{max + 1} exceeds/)

      call((max + 1).to_s)
    end

    it "reads the setting on each request" do
      expect(call((max + 1).to_s).first).to eq(413)

      stub_settings(:server => {:request => {:max_body_size => max * 2}})

      expect(call((max + 1).to_s).first).to eq(200)
    end
  end

  context "in the Rails middleware stack" do
    it "rejects an oversized request with security headers before the body is read" do
      input = StringIO.new
      env   = Rack::MockRequest.env_for("/api/vms", :method => "POST", :input => input, "CONTENT_TYPE" => "application/x-www-form-urlencoded")
      env["CONTENT_LENGTH"] = (Settings.server.request.max_body_size.to_i_with_method + 1).to_s

      expect(input).not_to receive(:read)

      status, headers, _body = Vmdb::Application.call(env)

      expect(status).to eq(413)
      expect(headers.keys.map(&:downcase)).to include("content-security-policy")
    end
  end
end
