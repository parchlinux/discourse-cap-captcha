import Component from "@glimmer/component";
import { service } from "@ember/service";
import CapCaptcha from "../../components/cap-captcha.gjs";

export default class CapCaptchaFieldsConnector extends Component {
  // Invitations and password resets are never challenged.
  static shouldRender(args) {
    return !["invite", "password-reset"].includes(args.context);
  }

  @service siteSettings;

  <template>
    {{#if this.siteSettings.cap_captcha_enabled}}
      <div class="code-login-email-step-fields-outlet cap-captcha-connector">
        <div class="input-group">
          <CapCaptcha />
        </div>
      </div>
    {{/if}}
  </template>
}
