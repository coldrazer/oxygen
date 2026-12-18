(function () {
  // Interactive draggable Oxygen HUD pill inside the hero stage
  const stage = document.getElementById("hudStage");
  const pill = document.getElementById("oxygenPill");
  const btnOn = document.getElementById("btnOn");
  const btnStart = document.getElementById("btnStart");
  const btnOff = document.getElementById("btnOff");
  const pillDot = document.getElementById("pillDot");
  const stageDot = document.getElementById("stageStateDot");
  const stageText = document.getElementById("stageStateText");
  const caption = document.getElementById("stageCaption");

  let hudMode = "on"; // "on" | "live" | "off"

  function pulsePill(cls) {
    pill.classList.remove("pulse-on", "pulse-live", "pulse-off");
    void pill.offsetWidth;
    pill.classList.add(cls);
    window.setTimeout(() => pill.classList.remove(cls), 550);
  }

  function renderHudState(mode) {
    hudMode = mode;
    btnOn.className = "pill-btn";
    btnStart.className = "pill-btn";
    btnOff.className = "pill-btn";
    pillDot.className = "pill-dot";
    stageDot.className = "state-dot";

    if (mode === "off") {
      pillDot.classList.add("is-off");
      stageDot.classList.add("is-off");
      btnStart.textContent = "START";
      btnOff.classList.add("is-off");
      btnOn.setAttribute("aria-pressed", "false");
      btnStart.setAttribute("aria-pressed", "false");
      btnOff.setAttribute("aria-pressed", "true");
      stageText.textContent = "MCP Disabled · Stopped";
      caption.innerHTML = "<strong>OFF:</strong> Active <code>oxygen</code> processes stopped &amp; MCP gate blocks calls immediately";
      pulsePill("pulse-off");
    } else if (mode === "live") {
      pillDot.classList.add("is-live");
      stageDot.classList.add("is-live");
      btnOn.classList.add("is-on-subtle");
      btnStart.textContent = "LIVE";
      btnStart.classList.add("is-live");
      btnOn.setAttribute("aria-pressed", "true");
      btnStart.setAttribute("aria-pressed", "true");
      btnOff.setAttribute("aria-pressed", "false");
      stageText.textContent = "Interactive Session Live";
      caption.innerHTML = "<strong>LIVE:</strong> Launched <code>oxygen run</code> · Press double-Esc or click <strong>OFF</strong> anytime";
      pulsePill("pulse-live");
    } else {
      stageDot.classList.add("is-on");
      btnStart.textContent = "START";
      btnOn.classList.add("is-on");
      btnOn.setAttribute("aria-pressed", "true");
      btnStart.setAttribute("aria-pressed", "false");
      btnOff.setAttribute("aria-pressed", "false");
      stageText.textContent = "MCP Enabled";
      caption.innerHTML = "<strong>ON:</strong> Oxygen MCP gate ready · Drag the pill anywhere or press <code>⌃⌥D</code>";
      pulsePill("pulse-on");
    }
  }

  btnOn.addEventListener("click", () => renderHudState("on"));
  btnStart.addEventListener("click", () => renderHudState(hudMode === "live" ? "on" : "live"));
  btnOff.addEventListener("click", () => renderHudState("off"));

  // Pointer drag handling clamped within the stage frame
  let dragging = false;
  let offsetX = 0;
  let offsetY = 0;

  pill.addEventListener("pointerdown", (e) => {
    if (e.target.closest("button")) return;
    dragging = true;
    const stageRect = stage.getBoundingClientRect();
    const pillRect = pill.getBoundingClientRect();
    pill.style.transform = "none";
    pill.style.left = `${pillRect.left - stageRect.left}px`;
    pill.style.top = `${pillRect.top - stageRect.top}px`;
    offsetX = e.clientX - pillRect.left;
    offsetY = e.clientY - pillRect.top;
    pill.classList.add("is-dragging");
    pill.setPointerCapture(e.pointerId);
  });

  pill.addEventListener("pointermove", (e) => {
    if (!dragging) return;
    const stageRect = stage.getBoundingClientRect();
    const pillRect = pill.getBoundingClientRect();
    const maxX = Math.max(8, stageRect.width - pillRect.width - 8);
    const maxY = Math.max(8, stageRect.height - pillRect.height - 8);
    const nextX = Math.min(maxX, Math.max(8, e.clientX - stageRect.left - offsetX));
    const nextY = Math.min(maxY, Math.max(8, e.clientY - stageRect.top - offsetY));
    pill.style.left = `${nextX}px`;
    pill.style.top = `${nextY}px`;
  });

  function stopDrag(e) {
    if (!dragging) return;
    dragging = false;
    pill.classList.remove("is-dragging");
    if (e && pill.hasPointerCapture(e.pointerId)) {
      pill.releasePointerCapture(e.pointerId);
    }
  }

  pill.addEventListener("pointerup", stopDrag);
  pill.addEventListener("pointercancel", stopDrag);

  // Install tabs
  const tabs = document.querySelectorAll(".tab");
  const panels = document.querySelectorAll(".code-panel");
  tabs.forEach((tab) => {
    tab.addEventListener("click", () => {
      const target = tab.dataset.tab;
      tabs.forEach((t) => {
        const active = t === tab;
        t.classList.toggle("is-active", active);
        t.setAttribute("aria-selected", String(active));
      });
      panels.forEach((p) => {
        p.classList.toggle("is-active", p.dataset.panel === target);
      });
    });
  });

  // Copy buttons
  document.querySelectorAll(".copy-btn").forEach((btn) => {
    btn.addEventListener("click", async () => {
      const el = document.getElementById(btn.dataset.copy);
      if (!el) return;
      try {
        await navigator.clipboard.writeText(el.innerText);
        const orig = btn.textContent;
        btn.textContent = "Copied";
        btn.classList.add("is-copied");
        window.setTimeout(() => {
          btn.textContent = orig;
          btn.classList.remove("is-copied");
        }, 1600);
      } catch (_err) {
        btn.textContent = "Select text";
      }
    });
  });
})();
