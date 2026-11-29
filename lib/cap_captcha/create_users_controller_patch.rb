# frozen_string_literal: true

module CapCaptcha
  module CreateUsersControllerPatch
    extend ActiveSupport::Concern
    included do
      before_action :check_captcha, only: [:create]
    end

    def check_captcha
      return unless (error = captcha_verification_error)

      fail_with("cap_captcha.#{error}")
    end

    include CaptchaVerification
  end
end
