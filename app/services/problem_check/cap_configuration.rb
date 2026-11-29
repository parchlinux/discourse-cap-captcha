# frozen_string_literal: true

class ProblemCheck::CapConfiguration < ProblemCheck
  self.priority = "high"

  def call
    if SiteSetting.cap_captcha_enabled && !cap_credentials_present?
      return problem
    end
    no_problem
  end

  private

  def cap_credentials_present?
    SiteSetting.cap_captcha_site_key.present? &&
      SiteSetting.cap_captcha_secret_key.present? &&
      SiteSetting.cap_captcha_server_url.present?
  end
end
