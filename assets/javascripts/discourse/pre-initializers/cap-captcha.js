import { ajax } from "discourse/lib/ajax";
import { withPluginApi } from "discourse/lib/plugin-api";
import { i18n } from "discourse-i18n";

function initializeCapCaptcha(api, container) {
  const siteSettings = container.lookup("service:site-settings");

  if (!siteSettings.cap_captcha_enabled) {
    return;
  }

  // Behavior transformers need a recent Discourse; on older versions the
  // signup form simply falls back to the classic create account flow.
  if (typeof api.registerBehaviorTransformer !== "function") {
    return;
  }

  const withCaptcha = async (next) => {
    const capCaptchaService = container.lookup("service:cap-captcha-service");
    capCaptchaService.submitted = true;

    if (capCaptchaService.invalid) {
      return {
        success: false,
        message: i18n("cap_captcha.missing_token"),
      };
    }

    try {
      await ajax("/cap-captcha/create.json", {
        data: { token: capCaptchaService.token },
        type: "POST",
      });
    } catch {
      capCaptchaService.reset();
      return {
        success: false,
        message: i18n("cap_captcha.verification_failed"),
      };
    }

    try {
      return await next();
    } finally {
      capCaptchaService.reset();
    }
  };

  // The challenge is solved before the code is emailed. Resending to the same
  // address reuses that solve, and invitations are never challenged.
  api.registerBehaviorTransformer("request-login-code", ({ next, context }) => {
    if (context?.isInvite || context?.resend) {
      return next();
    }

    return withCaptcha(next);
  });

  api.registerBehaviorTransformer("create-account", ({ next, context }) => {
    // Code login signups already solved the challenge before the code was sent.
    if (context?.codeLogin) {
      return next();
    }

    return withCaptcha(next);
  });
}

export default {
  name: "cap-captcha-initializer",
  before: "inject-discourse-objects",

  initialize(container) {
    withPluginApi((api) => initializeCapCaptcha(api, container));
  },
};
