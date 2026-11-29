import Component from "@glimmer/component";
import { service } from "@ember/service";
import CapCaptcha from "../../components/cap-captcha.gjs";

export default class CapCaptchaFieldsConnector extends Component {
  @service siteSettings;

  <template>
    {{#if this.siteSettings.cap_captcha_enabled}}
      <div
        class="create-account-after-user-fields-outlet cap-captcha-connector"
        ...attributes
      >
        <div class="input-group">
          <CapCaptcha />
        </div>
      </div>
    {{/if}}
  </template>
}
