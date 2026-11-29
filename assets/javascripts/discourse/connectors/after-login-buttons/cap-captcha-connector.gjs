import Component from "@glimmer/component";
import { service } from "@ember/service";
import CapCaptcha from "../../components/cap-captcha.gjs";

export default class CapCaptchaAfterLoginButtonsConnector extends Component {
  @service siteSettings;
  @service router;

  // The signup page already renders the widget together with the create
  // account form, so don't show a second one next to the social buttons.
  get duplicatedOnSignupPage() {
    return this.router.currentRouteName === "signup";
  }

  <template>
    {{#if
      (and
        this.siteSettings.cap_captcha_enabled
        (not this.duplicatedOnSignupPage)
      )
    }}
      <div class="after-login-buttons-outlet cap-captcha-connector">
        <CapCaptcha />
      </div>
    {{/if}}
  </template>
}
