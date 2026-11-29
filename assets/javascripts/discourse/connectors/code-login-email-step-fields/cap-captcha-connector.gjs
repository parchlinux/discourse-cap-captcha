import Component from "@glimmer/component";
import { service } from "@ember/service";
import CapCaptcha from "../../components/cap-captcha.gjs";

export default class CapCaptchaFieldsConnector extends Component {
  // Invitations carry their own proof of trust and are never challenged;
  // login codes and password resets are.
  static shouldRender(args) {
    return args.context !== "invite";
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
