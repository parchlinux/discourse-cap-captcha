# frozen_string_literal: true

RSpec.describe CapCaptcha::CaptchaController do
  before do
    SiteSetting.cap_captcha_enabled = true
    SiteSetting.cap_captcha_server_url = "https://cap.example.com"
    SiteSetting.cap_captcha_site_key = "test-site-key"
    SiteSetting.cap_captcha_secret_key = "test-secret-key"
  end

  describe "POST /cap-captcha/create" do
    it "stores token in server session with a 15 minute TTL" do
      post "/cap-captcha/create.json", params: { token: "site-key:id:secret" }

      expect(response.status).to eq(200)
      expect(response.parsed_body["success"]).to eq("OK")
      expect(server_session[CapCaptcha::SESSION_TOKEN_KEY]).to eq("site-key:id:secret")
      expect(server_session.ttl(CapCaptcha::SESSION_TOKEN_KEY)).to be_between(1, 900)
    end

    it "returns 400 when the token is missing" do
      post "/cap-captcha/create.json", params: {}

      expect(response.status).to eq(400)
    end

    it "returns 400 when the token is blank" do
      post "/cap-captcha/create.json", params: { token: "" }

      expect(response.status).to eq(400)
    end

    it "returns 404 when the plugin is disabled" do
      SiteSetting.cap_captcha_enabled = false

      post "/cap-captcha/create.json", params: { token: "site-key:id:secret" }

      expect(response.status).to eq(404)
    end
  end
end
