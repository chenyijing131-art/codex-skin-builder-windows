((cssText, artDataUrl, stillDataUrl, cutoutDataUrl) => {
  const STATE_KEY = "__CODEX_PAIMON_STARLIGHT_SKIN_STATE__";
  const STYLE_ID = "codex-paimon-starlight-skin-style";
  const CHROME_ID = "codex-paimon-starlight-skin-chrome";
  const CAPTION_ID = "codex-paimon-starlight-caption-icons";
  const VERSION = "1.8.8";
  const SIGNATURE_TEXT = "向着星辰与深渊，欢迎来到冒险家协会";
  window.__CODEX_PAIMON_STARLIGHT_SKIN_DISABLED__ = false;

  const previous = window[STATE_KEY];
  if (previous?.observer) previous.observer.disconnect();
  if (previous?.timer) clearInterval(previous.timer);
  if (previous?.scheduler?.timeout) clearTimeout(previous.scheduler.timeout);

  const isAvatarOverlay = new URL(location.href).searchParams.get("initialRoute") === "/avatar-overlay";
  if (isAvatarOverlay) {
    if (previous?.cleanup) previous.cleanup();
    document.documentElement?.classList.remove("codex-paimon-starlight-skin");
    document.documentElement?.style.removeProperty("--paimon-starlight-art");
    document.documentElement?.style.removeProperty("--paimon-starlight-cutout");
    document.getElementById(STYLE_ID)?.remove();
    document.getElementById(CHROME_ID)?.remove();
    return { installed: false, skipped: true, reason: "avatar-overlay" };
  }

  const prefersReducedMotion = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const selectedArt = prefersReducedMotion ? stillDataUrl : artDataUrl;
  const dataUrlToObjectUrl = (dataUrl) => {
    const comma = dataUrl.indexOf(",");
    const mime = dataUrl.slice(5, dataUrl.indexOf(";"));
    const binary = atob(dataUrl.slice(comma + 1));
    const bytes = new Uint8Array(binary.length);
    for (let index = 0; index < binary.length; index += 1) bytes[index] = binary.charCodeAt(index);
    return URL.createObjectURL(new Blob([bytes], { type: mime }));
  };
  const canReuseAssets = previous?.version === VERSION;
  if (!canReuseAssets) {
    if (previous?.artUrl) URL.revokeObjectURL(previous.artUrl);
    if (previous?.cutoutUrl) URL.revokeObjectURL(previous.cutoutUrl);
  }
  const artUrl = canReuseAssets && previous?.artUrl ? previous.artUrl : dataUrlToObjectUrl(selectedArt);
  const cutoutUrl = canReuseAssets && previous?.cutoutUrl ? previous.cutoutUrl : dataUrlToObjectUrl(cutoutDataUrl);

  const cleanRivalSkin = (stateKey, rootClass, styleId, chromeId, artVariable) => {
    const rivalState = window[stateKey];
    if (rivalState?.cleanup) {
      rivalState.cleanup();
      return;
    }
    document.documentElement?.classList.remove(rootClass);
    document.documentElement?.style.removeProperty(artVariable);
    document.getElementById(styleId)?.remove();
    document.getElementById(chromeId)?.remove();
  };

  const ensure = () => {
    if (window.__CODEX_PAIMON_STARLIGHT_SKIN_DISABLED__) return;
    const root = document.documentElement;
    if (!root) return;

    cleanRivalSkin(
      "__CODEX_DREAM_SKIN_STATE__",
      "codex-dream-skin",
      "codex-dream-skin-style",
      "codex-dream-skin-chrome",
      "--dream-art"
    );
    cleanRivalSkin(
      "__CODEX_SALARY_CAT_SKIN_STATE__",
      "codex-monthly-salary-cat-skin",
      "codex-monthly-salary-cat-skin-style",
      "codex-monthly-salary-cat-skin-chrome",
      "--salary-cat-art"
    );

    root.classList.add("codex-paimon-starlight-skin");
    root.style.setProperty("--paimon-starlight-art", `url("${artUrl}")`);
    root.style.setProperty("--paimon-starlight-cutout", `url("${cutoutUrl}")`);

    let style = document.getElementById(STYLE_ID);
    if (!style) {
      style = document.createElement("style");
      style.id = STYLE_ID;
      (document.head || root).appendChild(style);
    }
    if (style.dataset.paimonStarlightVersion !== VERSION || style.textContent !== cssText) {
      style.textContent = cssText;
      style.dataset.paimonStarlightVersion = VERSION;
    }

    const shellMain = document.querySelector("main.main-surface") || document.querySelector("main");
    const home = document.querySelector('[role="main"]:has([data-testid="home-icon"])');
    for (const candidate of document.querySelectorAll('[role="main"].paimon-starlight-home')) {
      if (candidate !== home) candidate.classList.remove("paimon-starlight-home");
    }
    if (home) home.classList.add("paimon-starlight-home");

    if (!shellMain || !document.body) return;
    let captionIcons = document.getElementById(CAPTION_ID);
    if (!captionIcons || captionIcons.parentElement !== document.body) {
      captionIcons?.remove();
      captionIcons = document.createElement("div");
      captionIcons.id = CAPTION_ID;
      captionIcons.setAttribute("aria-hidden", "true");
      captionIcons.innerHTML = '<i class="paimon-caption-min"></i><i class="paimon-caption-max"></i><i class="paimon-caption-close"></i>';
      document.body.appendChild(captionIcons);
    }
    shellMain.classList.toggle("paimon-starlight-home-shell", Boolean(home));
    let chrome = document.getElementById(CHROME_ID);
    if (!chrome || chrome.parentElement !== document.body) {
      chrome?.remove();
      chrome = document.createElement("div");
      chrome.id = CHROME_ID;
      chrome.setAttribute("aria-hidden", "true");
      chrome.innerHTML = `
        <div class="paimon-starlight-brand">
          <span class="paimon-starlight-note">✦</span>
          <span><b>派蒙 · 星愿导航</b><small>PAIMON · STARLIGHT · CODEX</small></span>
        </div>
        <div class="paimon-starlight-signature">${SIGNATURE_TEXT}</div>
        <div class="paimon-starlight-sparkles"><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i></div>
        <div class="paimon-starlight-ribbon"><span>✦</span> 派蒙正在为你导航 <span>✦</span></div>
        <div class="paimon-starlight-orbit"></div>`;
      document.body.appendChild(chrome);
    }
    const signature = chrome.querySelector(".paimon-starlight-signature");
    if (signature && signature.textContent !== SIGNATURE_TEXT) signature.textContent = SIGNATURE_TEXT;

    const shellBox = shellMain.getBoundingClientRect();
    chrome.style.left = `${Math.round(shellBox.left)}px`;
    chrome.style.top = `${Math.round(shellBox.top)}px`;
    chrome.style.width = `${Math.round(shellBox.width)}px`;
    chrome.style.height = `${Math.round(shellBox.height)}px`;
    chrome.classList.toggle("paimon-starlight-home-shell", Boolean(home));
  };

  const cleanup = () => {
    window.__CODEX_PAIMON_STARLIGHT_SKIN_DISABLED__ = true;
    document.documentElement?.classList.remove("codex-paimon-starlight-skin");
    document.documentElement?.style.removeProperty("--paimon-starlight-art");
    document.documentElement?.style.removeProperty("--paimon-starlight-cutout");
    document.querySelectorAll(".paimon-starlight-home").forEach((node) => node.classList.remove("paimon-starlight-home"));
    document.querySelectorAll(".paimon-starlight-home-shell").forEach((node) => node.classList.remove("paimon-starlight-home-shell"));
    document.getElementById(STYLE_ID)?.remove();
    document.getElementById(CHROME_ID)?.remove();
    document.getElementById(CAPTION_ID)?.remove();
    const state = window[STATE_KEY];
    state?.observer?.disconnect();
    if (state?.timer) clearInterval(state.timer);
    if (state?.scheduler?.timeout) clearTimeout(state.scheduler.timeout);
    if (state?.artUrl) URL.revokeObjectURL(state.artUrl);
    if (state?.cutoutUrl) URL.revokeObjectURL(state.cutoutUrl);
    delete window[STATE_KEY];
    return true;
  };

  const scheduler = { timeout: null };
  const scheduleEnsure = () => {
    if (scheduler.timeout) clearTimeout(scheduler.timeout);
    scheduler.timeout = setTimeout(() => {
      scheduler.timeout = null;
      ensure();
    }, 180);
  };
  const observer = new MutationObserver(scheduleEnsure);
  observer.observe(document.documentElement, { childList: true, subtree: true });
  const timer = setInterval(ensure, 5000);
  window[STATE_KEY] = { ensure, cleanup, observer, timer, scheduler, artUrl, cutoutUrl, version: VERSION };
  ensure();
  return { installed: true, version: VERSION };
})(__PAIMON_STARLIGHT_CSS_JSON__, __PAIMON_STARLIGHT_ART_JSON__, __PAIMON_STARLIGHT_STILL_JSON__, __PAIMON_STARLIGHT_CUTOUT_JSON__)
