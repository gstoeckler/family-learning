// Moonlight Academy — decorative floating particles, inspired by the workshop timer.
// No network access, no account data; motion preference is local to this device.
(() => {
  "use strict";
  if (document.getElementById("moonlight-waves")) return;
  const canvas = document.createElement("canvas");
  canvas.id = "moonlight-waves";
  canvas.setAttribute("aria-hidden", "true");
  let ctx;
  try { ctx = canvas.getContext("2d"); } catch { return; }
  if (!ctx) return;
  document.body.prepend(canvas);
  const reduced = window.matchMedia("(prefers-reduced-motion: reduce)");
  const key = "moonlight-background-motion";
  let userOff = false;
  try { userOff = localStorage.getItem(key) === "off"; } catch {}
  let width = 0, height = 0, dots = [], frame = null, lastDraw = -Infinity, pageActive = true;
  const setting = document.createElement("div");
  setting.className = "motion-setting";
  const toggle = document.createElement("button");
  toggle.type = "button";
  toggle.className = "secondary motion-toggle";
  setting.append(toggle);
  const destination = document.getElementById("account-panel") || document.querySelector("main");
  if (destination) destination.append(setting);
  const colors = ["198,167,242", "198,167,242", "232,199,135", "233,180,211"];
  function resize() {
    width = Math.max(1, window.innerWidth);
    height = Math.max(1, window.innerHeight);
    const ratio = Math.min(window.devicePixelRatio || 1, 1.75);
    canvas.width = Math.floor(width * ratio);
    canvas.height = Math.floor(height * ratio);
    ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
    const count = Math.max(36, Math.min(92, Math.floor(width / 17)));
    dots = Array.from({length: count}, (_, i) => ({
      x: (i / count) * width + Math.random() * 22,
      baseY: height * (0.12 + Math.random() * 0.80),
      radius: 1.1 + Math.random() * 2.0,
      speed: 0.00011 + Math.random() * 0.00015,
      phase: Math.random() * Math.PI * 2,
      amplitude: 12 + Math.random() * 36,
      alpha: 0.16 + Math.random() * 0.24,
      color: colors[i % colors.length]
    }));
  }
  function draw(time) {
    ctx.clearRect(0, 0, width, height);
    for (const dot of dots) {
      const wave = Math.sin(dot.x * 0.008 + time * dot.speed * 5 + dot.phase);
      const driftX = Math.sin(time * dot.speed + dot.phase) * 20;
      ctx.beginPath();
      ctx.arc(dot.x + driftX, dot.baseY + wave * dot.amplitude, dot.radius, 0, Math.PI * 2);
      ctx.fillStyle = "rgba(" + dot.color + "," + dot.alpha + ")";
      ctx.fill();
    }
  }
  function enabled() { return !userOff && !reduced.matches; }
  function running() { return enabled() && !document.hidden && pageActive; }
  function stop() {
    if (frame !== null) window.cancelAnimationFrame(frame);
    frame = null;
  }
  function tick(time) {
    frame = null;
    if (!running()) return;
    if (time - lastDraw >= 1000 / 30 - 1) {
      draw(time);
      lastDraw = time;
    }
    frame = window.requestAnimationFrame(tick);
  }
  function refresh() {
    const on = enabled();
    canvas.hidden = !on;
    toggle.textContent = reduced.matches ? "Hintergrundanimation aus (Systemeinstellung)" :
      on ? "Hintergrundanimation ausschalten" : "Hintergrundanimation einschalten";
    toggle.disabled = reduced.matches;
    if (!running()) { stop(); return; }
    if (frame === null) {
      lastDraw = -Infinity;
      frame = window.requestAnimationFrame(tick);
    }
  }
  toggle.addEventListener("click", () => {
    userOff = !userOff;
    try { localStorage.setItem(key, userOff ? "off" : "on"); } catch {}
    refresh();
  });
  window.addEventListener("resize", resize, {passive: true});
  document.addEventListener("visibilitychange", refresh);
  window.addEventListener("pagehide", () => { pageActive = false; stop(); });
  window.addEventListener("pageshow", () => { pageActive = true; resize(); refresh(); });
  if (reduced.addEventListener) reduced.addEventListener("change", refresh);
  else if (reduced.addListener) reduced.addListener(refresh);
  resize();
  refresh();
})();
