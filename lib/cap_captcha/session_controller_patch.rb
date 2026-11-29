# frozen_string_literal: true

module CapCaptcha
  module SessionControllerPatch
    LOGIN_CODE_CAPTCHA_KEY_PREFIX = "cap_captcha_login_code_"
    LOGIN_CODE_CAPTCHA_TTL = 1.hour
    FORGOT_PASSWORD_CAPTCHA_KEY_PREFIX = "cap_captcha_forgot_password_"
    FORGOT_PASSWORD_CAPTCHA_TTL = 1.hour

    # The challenge is solved before any code is emailed, so bots cannot use
    # this endpoint to send mail to arbitrary addresses. Whether the address
    # belongs to an account must not change the response, so logins and
    # signups are challenged alike.
    def create_login_code
      return super unless defined?(super)

      if login_code_captcha_required? && login_code_captcha_proof.nil?
        if (error = captcha_verification_error)
          render json: { error: I18n.t("cap_captcha.#{error}") }
          return
        end

        server_session.set(login_code_captcha_key, true, expires: LOGIN_CODE_CAPTCHA_TTL)
      end

      super
    end

    # Resending to the same address reuses that solve.
    def forgot_password
      return super unless defined?(super)

      if forgot_password_captcha_required? && forgot_password_captcha_proof.nil?
        if (error = captcha_verification_error)
          return render_json_error(I18n.t("cap_captcha.#{error}"))
        end

        server_session.set(
          forgot_password_captcha_key,
          true,
          expires: FORGOT_PASSWORD_CAPTCHA_TTL,
        )
      end

      super
    end

    private

    def login_code_captcha_required?
      SiteSetting.cap_captcha_enabled && params[:invite_key].blank? && !is_api?
    end

    def login_code_captcha_proof
      return if params[:email].blank?

      server_session[login_code_captcha_key]
    end

    def login_code_captcha_key
      email = params[:email].to_s.strip.downcase
      "#{LOGIN_CODE_CAPTCHA_KEY_PREFIX}#{Digest::SHA256.hexdigest(email)}"
    end

    def forgot_password_captcha_required?
      SiteSetting.cap_captcha_enabled && current_user.nil?
    end

    def forgot_password_captcha_proof
      return if params[:login].blank?

      server_session[forgot_password_captcha_key]
    end

    def forgot_password_captcha_key
      login = params[:login].to_s.strip.downcase
      "#{FORGOT_PASSWORD_CAPTCHA_KEY_PREFIX}#{Digest::SHA256.hexdigest(login)}"
    end

    include CaptchaVerification
  end
end
