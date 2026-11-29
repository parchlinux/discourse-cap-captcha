import { tracked } from "@glimmer/tracking";
import EmberObject from "@ember/object";
import Service from "@ember/service";
import { disableImplicitInjections } from "discourse/lib/implicit-injections";
import { i18n } from "discourse-i18n";

@disableImplicitInjections
export default class CapCaptchaService extends Service {
  @tracked invalid = true;
  @tracked submitted = false;
  @tracked token = null;
  widget = null;

  get submitFailed() {
    return this.submitted && this.invalid;
  }

  get inputValidation() {
    return EmberObject.create({
      failed: this.invalid,
      reason: i18n("cap_captcha.missing_token"),
    });
  }

  registerWidget(widget) {
    this.widget = widget;
  }

  setToken(token) {
    this.token = token;
    this.invalid = !token;
  }

  reset() {
    this.invalid = true;
    this.submitted = false;
    this.token = null;
    this.widget?.reset?.();
  }
}
