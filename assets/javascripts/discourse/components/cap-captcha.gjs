import Component from "@glimmer/component";
import { service } from "@ember/service";
import { modifier as modifierFn } from "ember-modifier";
import { ajax } from "discourse/lib/ajax";
import { bind } from "discourse/lib/decorators";
import loadScript from "discourse/lib/load-script";
import DAsyncContent from "discourse/ui-kit/d-async-content";
import DInputTip from "discourse/ui-kit/d-input-tip";
import I18n, { i18n } from "discourse-i18n";

// Locales the Cap widget ships translations for. The widget picks these up
// on its own, so Discourse overrides are only applied for other locales.
const WIDGET_SHIPPED_LOCALES = [
  "en",
  "zh-cn",
  "es",
  "hi",
  "ar",
  "pt",
  "ru",
  "ja",
  "de",
  "fr",
];

// Pinned so upgrades cannot break the site; override with the
// cap_captcha_widget_url site setting if a different build is needed.
const CDN_WIDGET_URL = "https://cdn.jsdelivr.net/npm/cap-widget@0.1.65";

const WIDGET_LABEL_KEYS = [
  "initial-state",
  "verifying-label",
  "solved-label",
  "error-label",
  "required-label",
  "troubleshooting-label",
  "csp-error-label",
  "wasm-disabled",
  "group-aria-label",
  "verify-aria-label",
  "verifying-aria-label",
  "verified-aria-label",
  "error-aria-label",
];

export default class CapCaptcha extends Component {
  @service capCaptchaService;
  @service siteSettings;

  get serverUrl() {
    return (this.siteSettings.cap_captcha_server_url || "")
      .trim()
      .replace(/\/+$/, "");
  }

  get siteKey() {
    return (this.siteSettings.cap_captcha_site_key || "").trim();
  }

  get configured() {
    return Boolean(this.serverUrl && this.siteKey);
  }

  // The widget's instrumentation frame runs inside a srcdoc iframe and needs
  // the page's CSP nonce, otherwise the solve fails with instr_csp_blocked.
  @bind
  applyCspNonce() {
    if (window.CAP_SCRIPT_NONCE) {
      return;
    }

    const script = document.querySelector("script[nonce]");
    const nonce = script?.nonce || script?.getAttribute("nonce");
    if (nonce) {
      window.CAP_SCRIPT_NONCE = nonce;
    }
  }

  // Gated flows that complete without a form submission (social logins,
  // password reset) rely on the token already being in the server session,
  // so every solve is deposited right away.
  @bind
  async depositToken(token) {
    if (!token) {
      return;
    }

    try {
      await ajax("/cap-captcha/create.json", {
        data: { token },
        type: "POST",
      });
    } catch (error) {
      // eslint-disable-next-line no-console
      console.warn("Cap captcha token deposit failed:", error);
    }
  }

  @bind
  async loadWidgetScript() {
    if (customElements.get("cap-widget") || !this.configured) {
      return;
    }

    this.applyCspNonce();

    const configuredUrl = (this.siteSettings.cap_captcha_widget_url || "").trim();
    const selfHostedUrl = configuredUrl || `${this.serverUrl}/assets/widget.js`;

    if (!configuredUrl) {
      // The Cap server serves the solver's WASM files alongside the widget,
      // so nothing is fetched from a third-party host.
      window.CAP_CUSTOM_WASM_URL = `${this.serverUrl}/assets/cap_wasm_bg.wasm`;
      window.CAP_CUSTOM_HASHWX_URL = `${this.serverUrl}/assets/hashwx.wasm`;
    }

    try {
      await loadScript(selfHostedUrl);
      if (customElements.get("cap-widget")) {
        return;
      }
    } catch {
      // The Cap server does not serve widget files (its asset server is
      // disabled) or is unreachable, so fall back to the public CDN.
    }

    delete window.CAP_CUSTOM_WASM_URL;
    delete window.CAP_CUSTOM_HASHWX_URL;
    await loadScript(CDN_WIDGET_URL);
  }

  renderWidget = modifierFn((element) => {
    if (!this.configured) {
      return;
    }

    const widget = document.createElement("cap-widget");
    widget.setAttribute(
      "data-cap-api-endpoint",
      `${this.serverUrl}/${this.siteKey}/`,
    );
    this.applyWidgetLocale(widget);

    const onSolve = (event) => {
      const token = event.detail?.token;
      this.capCaptchaService.setToken(token);
      this.depositToken(token);
    };
    const onReset = () => {
      this.capCaptchaService.setToken(null);
    };
    const onError = (event) => {
      // eslint-disable-next-line no-console
      console.warn(
        "Cap widget error:",
        event.detail?.code,
        event.detail?.message,
      );
      this.capCaptchaService.setToken(null);
    };

    widget.addEventListener("solve", onSolve);
    widget.addEventListener("reset", onReset);
    widget.addEventListener("error", onError);
    element.appendChild(widget);
    this.capCaptchaService.registerWidget(widget);

    return () => {
      widget.removeEventListener("solve", onSolve);
      widget.removeEventListener("reset", onReset);
      widget.removeEventListener("error", onError);
      widget.remove();
    };
  });

  applyWidgetLocale(widget) {
    const locale = I18n.currentLocale().replace("_", "-").toLowerCase();
    if (WIDGET_SHIPPED_LOCALES.includes(locale)) {
      return;
    }

    WIDGET_LABEL_KEYS.forEach((key) => {
      widget.setAttribute(
        `data-cap-i18n-${key}`,
        i18n(`cap_captcha.widget.${key.replace(/-/g, "_")}`),
      );
    });
  }

  <template>
    <DAsyncContent @asyncData={{this.loadWidgetScript}}>
      <:loading>
        <div class="cap-captcha-container cap-captcha-loading">
          {{i18n "loading"}}
        </div>
      </:loading>
      <:content>
        <div class="cap-captcha-container" {{this.renderWidget}}></div>
      </:content>
      <:error>
        <div class="alert alert-error">
          {{i18n "cap_captcha.contact_system_administrator"}}
        </div>
      </:error>
    </DAsyncContent>

    {{#if this.capCaptchaService.submitFailed}}
      <DInputTip @validation={{this.capCaptchaService.inputValidation}} />
    {{/if}}
  </template>
}
