# frozen_string_literal: true

# name: discourse-cap-captcha
# about: Adds Cap (https://trycap.dev) captcha protection to the sign up and login flows
# version: 0.2.0
# authors: Parch Linux
# url: https://github.com/parchlinux/discourse-cap-captcha

enabled_site_setting :cap_captcha_enabled

register_asset "stylesheets/common/cap-captcha.scss"

module ::CapCaptcha
  PLUGIN_NAME = "discourse-cap-captcha"
end

require_relative "lib/cap_captcha/engine"

after_initialize do
  require_relative "lib/cap_captcha/captcha_verification"
  require_relative "lib/cap_captcha/create_users_controller_patch"
  require_relative "lib/cap_captcha/session_controller_patch"
  require_relative "lib/cap_captcha/omniauth_callbacks_controller_patch"

  reloadable_patch { UsersController.include(CapCaptcha::CreateUsersControllerPatch) }
  reloadable_patch { SessionController.prepend(CapCaptcha::SessionControllerPatch) }
  reloadable_patch {
    Users::OmniauthCallbacksController.prepend(
      CapCaptcha::OmniauthCallbacksControllerPatch,
    )
  }

  require_relative "app/services/problem_check/cap_configuration"
  register_problem_check ProblemCheck::CapConfiguration
end
