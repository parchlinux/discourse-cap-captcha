# frozen_string_literal: true

module CapCaptcha
  module OmniauthCallbacksControllerPatch
    # The challenge is solved on the login form before the provider redirect,
    # so the token must already be in the session when the callback arrives.
    # Association requests made by already logged-in users are never challenged.
    def complete
      if external_login_captcha_required? && (error = captcha_verification_error)
        flash[:error] = I18n.t("cap_captcha.#{error}")
        return render "failure"
      end

      super
    end

    private

    def external_login_captcha_required?
      SiteSetting.cap_captcha_enabled &&
        SiteSetting.cap_captcha_site_key.present? &&
        SiteSetting.cap_captcha_secret_key.present? &&
        SiteSetting.cap_captcha_server_url.present? &&
        current_user.nil?
    end

    include CaptchaVerification
  end
end
