# frozen_string_literal: true

module CapCaptcha
  SESSION_TOKEN_KEY = "cap_captcha_token"

  module CaptchaVerification
    private

    def captcha_verification_error
      return unless SiteSetting.cap_captcha_enabled
      return :captcha_not_configured unless configured?

      captcha_provider = CapProvider.new
      captcha_token = captcha_provider.fetch_captcha_token(server_session)
      return :captcha_verification_failed if captcha_token.blank?

      captcha_provider.validate_captcha_response(
        captcha_provider.send_captcha_verification(captcha_token),
      )
      nil
    rescue StandardError => e
      Rails.logger.warn("Cap captcha verification error: #{e.class} - #{e.message}")
      :captcha_verification_failed
    end

    def configured?
      SiteSetting.cap_captcha_site_key.present? &&
        SiteSetting.cap_captcha_secret_key.present? &&
        SiteSetting.cap_captcha_server_url.present?
    end
  end

  class CapProvider
    def fetch_captcha_token(server_session)
      token = server_session[SESSION_TOKEN_KEY]
      server_session.delete(SESSION_TOKEN_KEY)
      token
    end

    def captcha_verification_url
      "#{SiteSetting.cap_captcha_server_url.strip.chomp('/')}/#{SiteSetting.cap_captcha_site_key.strip}/siteverify"
    end

    def send_captcha_verification(captcha_token)
      uri = URI.parse(captcha_verification_url)

      http = FinalDestination::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = 5
      http.read_timeout = 10

      request = FinalDestination::HTTP::Post.new(uri.request_uri)
      request["Content-Type"] = "application/json"
      request.body = {
        secret: SiteSetting.cap_captcha_secret_key,
        response: captcha_token,
      }.to_json

      http.request(request)
    end

    def validate_captcha_response(response)
      raise Discourse::InvalidAccess if response.code.to_i >= 500

      response_json = JSON.parse(response.body)

      if response_json["success"].nil? || response_json["success"] == false
        Rails.logger.warn(
          "Cap siteverify rejected the token (HTTP #{response.code}): #{response_json["error"].inspect}",
        )
        raise Discourse::InvalidAccess
      end

      response_json
    end
  end
end
