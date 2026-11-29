# frozen_string_literal: true

Discourse::Application.routes.draw do
  mount ::CapCaptcha::Engine, at: "cap-captcha"
end

CapCaptcha::Engine.routes.draw do
  post "/create" => "captcha#create"
end
