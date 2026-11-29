# frozen_string_literal: true

module CapCaptcha
  class CaptchaController < ::ApplicationController
    requires_plugin PLUGIN_NAME

    before_action :ensure_config
    skip_before_action :redirect_to_login_if_required

    # Long enough to survive a social login redirect or a forgotten-password
    # click after the widget solved, and refreshed on every re-solve.
    TOKEN_TTL = 15.minutes

    def create
      server_session.set(SESSION_TOKEN_KEY, params[:token], expires: TOKEN_TTL)
      render json: { success: "OK" }
    end

    private

    def ensure_config
      unless SiteSetting.cap_captcha_enabled
        raise Discourse::NotFound
      end
      raise Discourse::InvalidParameters.new(:token) if params[:token].blank?
    end
  end
end
