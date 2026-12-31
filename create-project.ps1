<#
.SYNOPSIS
  create-project.ps1 - scaffold the Open Call audition site (React + Vite + GitHub Pages)

.DESCRIPTION
  Writes all project files into a target directory. Re-runnable: existing
  files are overwritten with the same content.

.PARAMETER Target
  Target directory. Defaults to the current directory.

.EXAMPLE
  .\create-project.ps1
  .\create-project.ps1 C:\projects\open-call
#>

param(
  [string]$Target = "."
)

$ErrorActionPreference = "Stop"

# Resolve / create target
if (-not (Test-Path -LiteralPath $Target)) {
  New-Item -ItemType Directory -Path $Target -Force | Out-Null
}
$Target = (Resolve-Path -LiteralPath $Target).Path
Set-Location -LiteralPath $Target

Write-Host "-> Scaffolding project in: $Target" -ForegroundColor Cyan

# Ensure directories
$dirs = @("src", "src\components", "public", "public\audio", ".github", ".github\workflows")
foreach ($d in $dirs) {
  if (-not (Test-Path -LiteralPath $d)) {
    New-Item -ItemType Directory -Path $d -Force | Out-Null
  }
}

# Helper: write UTF-8 (no BOM) file from a here-string
function Write-TextFile {
  param(
    [Parameter(Mandatory)][string]$Path,
    [Parameter(Mandatory)][string]$Content
  )
  $normalized = $Content -replace "`r`n", "`n"
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  $full = Join-Path $Target $Path
  $dir = Split-Path -Parent $full
  if ($dir -and -not (Test-Path -LiteralPath $dir)) {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
  }
  [System.IO.File]::WriteAllText($full, $normalized, $utf8NoBom)
}

# ---------- package.json ----------
Write-TextFile "package.json" @'
{
  "name": "open-call-audition",
  "private": true,
  "version": "0.1.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "react": "^18.3.1",
    "react-dom": "^18.3.1"
  },
  "devDependencies": {
    "@vitejs/plugin-react": "^4.3.1",
    "vite": "^5.4.0"
  }
}
'@

# ---------- vite.config.js ----------
Write-TextFile "vite.config.js" @'
import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

// For a project site (https://<user>.github.io/<repo>/), set base to "/<repo>/".
// For a user site (https://<user>.github.io/), keep base as "/".
export default defineConfig({
  plugins: [react()],
  base: "/",
});
'@

# ---------- .gitignore ----------
Write-TextFile ".gitignore" @'
node_modules
dist
.DS_Store
*.local
.env
.env.*
'@

# ---------- GitHub Actions workflow ----------
Write-TextFile ".github\workflows\deploy.yml" @'
name: Deploy to GitHub Pages

on:
  push:
    branches: [main]
  workflow_dispatch:

permissions:
  contents: read
  pages: write
  id-token: write

concurrency:
  group: pages
  cancel-in-progress: true

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: 20
          cache: npm
      - run: npm ci
      - run: npm run build
      - uses: actions/upload-pages-artifact@v3
        with:
          path: dist

  deploy:
    needs: build
    runs-on: ubuntu-latest
    environment:
      name: github-pages
      url: ${{ steps.deployment.outputs.page_url }}
    steps:
      - id: deployment
        uses: actions/deploy-pages@v4
'@

# ---------- index.html ----------
Write-TextFile "index.html" @'
<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Open Call - Audition for [Project Name]</title>
    <meta name="description" content="Open call for dancers and actors to audition for [Project Name]. Learn about the project and apply online." />
    <meta property="og:type" content="website" />
    <meta property="og:title" content="Open Call - Audition for [Project Name]" />
    <meta property="og:description" content="Open call for dancers and actors. Learn about the project and apply online." />
    <meta property="og:url" content="https://yourusername.github.io/" />
    <meta property="og:image" content="https://yourusername.github.io/og-image.jpg" />
    <meta name="twitter:card" content="summary_large_image" />
    <meta name="twitter:title" content="Open Call - Audition for [Project Name]" />
    <meta name="twitter:description" content="Open call for dancers and actors. Apply online." />
    <meta name="twitter:image" content="https://yourusername.github.io/og-image.jpg" />
    <link rel="icon" type="image/svg+xml" href="/favicon.svg" />
    <link rel="preload" as="audio" href="/audio/StartAudition.mp3" />
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.jsx"></script>
  </body>
</html>
'@

# ---------- public/favicon.svg ----------
Write-TextFile "public\favicon.svg" @'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">
  <rect width="32" height="32" rx="6" fill="#1a1a2e"/>
  <circle cx="16" cy="16" r="7" fill="none" stroke="#e94560" stroke-width="2.5"/>
  <circle cx="16" cy="16" r="2.5" fill="#e94560"/>
</svg>
'@

# ---------- public/video-thumb.svg ----------
Write-TextFile "public\video-thumb.svg" @'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 800" preserveAspectRatio="xMidYMid slice">
  <rect width="600" height="800" fill="#1a1a2e"/>
  <rect x="40" y="40" width="520" height="720" fill="none" stroke="#e94560" stroke-width="3" stroke-dasharray="14 10" opacity="0.6"/>
  <text x="300" y="380" text-anchor="middle" fill="#e94560" font-family="sans-serif" font-size="34" font-weight="700">VIDEO</text>
  <text x="300" y="430" text-anchor="middle" fill="#c9c9e0" font-family="sans-serif" font-size="22">portrait thumb (600x800)</text>
</svg>
'@

# ---------- public/project-video.mp4 (dummy via ffmpeg, or README fallback) ----------
$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
if ($ffmpeg) {
  Write-Host "-> Generating placeholder video with ffmpeg..." -ForegroundColor Cyan
  & ffmpeg -y -loglevel error `
    -f lavfi -i "color=c=0x1a1a2e:s=1280x720:d=10" `
    -f lavfi -i "sine=frequency=440:duration=10" `
    -vf "drawtext=text='Project video placeholder':fontcolor=white:fontsize=48:x=(w-text_w)/2:y=(h-text_h)/2" `
    -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest -movflags +faststart `
    (Join-Path $Target "public\project-video.mp4")
  if ($LASTEXITCODE -ne 0) {
    Write-Host "! ffmpeg failed. Writing README fallback." -ForegroundColor Yellow
    $ffmpeg = $null
  }
}
if (-not $ffmpeg) {
  Write-Host "! ffmpeg not found - writing public\VIDEO_README.txt instead." -ForegroundColor Yellow
  Write-TextFile "public\VIDEO_README.txt" @'
Place your project video here as `project-video.mp4`.
The About section thumbnail opens this file in a fullscreen overlay.

Generate a dummy with ffmpeg:
  ffmpeg -f lavfi -i color=c=0x1a1a2e:s=1280x720:d=10 ^
    -f lavfi -i sine=frequency=440:duration=10 ^
    -vf "drawtext=text='Project video placeholder':fontcolor=white:fontsize=48:x=(w-text_w)/2:y=(h-text_h)/2" ^
    -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest -movflags +faststart ^
    public\project-video.mp4
'@
}

# ---------- public/audio/README.txt ----------
Write-TextFile "public\audio\README.txt" @'
Audition audio assets
=====================

Place your audio files in this folder. The Audition component
(src/components/Audition.jsx) references them by these names by default.
Use .mp3 (or change the extensions in the SET_A / SET_B / START / END
constants at the top of Audition.jsx).

Required files:
  StartAudition.mp3    Fixed clip played when the audition starts.
  EndAudition.mp3      Fixed clip played when the 3-minute cap expires.

Set A (each clip max 2 seconds):
  a1.mp3
  a2.mp3
  a3.mp3

Set B (each clip max 2 seconds):
  b1.mp3
  b2.mp3
  b3.mp3

To add more clips, add files here and append their paths to SET_A / SET_B
in src/components/Audition.jsx.

To generate silent dummy files quickly (requires ffmpeg):
  ffmpeg -f lavfi -i anullsrc=r=44100:cl=stereo -t 1 -c:a libmp3lame StartAudition.mp3
  ffmpeg -f lavfi -i anullsrc=r=44100:cl=stereo -t 1 -c:a libmp3lame a1.mp3
  ... (repeat for each file)
'@

# ---------- src/main.jsx ----------
Write-TextFile "src\main.jsx" @'
import React from "react";
import ReactDOM from "react-dom/client";
import App from "./App.jsx";
import "./styles.css";

ReactDOM.createRoot(document.getElementById("root")).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>
);
'@

# ---------- src/App.jsx ----------
Write-TextFile "src\App.jsx" @'
import { useEffect, useState } from "react";
import Nav from "./components/Nav.jsx";
import Hero from "./components/Hero.jsx";
import About from "./components/About.jsx";
import Roles from "./components/Roles.jsx";
import Process from "./components/Process.jsx";
import ApplicationForm from "./components/ApplicationForm.jsx";
import Audition from "./components/Audition.jsx";
import Footer from "./components/Footer.jsx";

function useHashRoute() {
  const [hash, setHash] = useState(() => window.location.hash);
  useEffect(() => {
    const onChange = () => setHash(window.location.hash);
    window.addEventListener("hashchange", onChange);
    return () => window.removeEventListener("hashchange", onChange);
  }, []);
  return hash;
}

export default function App() {
  const hash = useHashRoute();
  const isAudition = hash === "#/audition";

  return (
    <>
      <a href="#main" className="skip-link">Skip to main content</a>
      <Nav />
      <main id="main">
        {isAudition ? (
          <Audition />
        ) : (
          <>
            <Hero />
            <About />
            <Roles />
            <Process />
            <ApplicationForm />
          </>
        )}
      </main>
      <Footer />
    </>
  );
}
'@

# ---------- src/components/Nav.jsx ----------
Write-TextFile "src\components\Nav.jsx" @'
import { useState } from "react";

const links = [
  { href: "#about", label: "About" },
  { href: "#roles", label: "Roles" },
  { href: "#process", label: "Process" },
  { href: "#apply", label: "Apply" },
  { href: "#/audition", label: "Audition" },
];

export default function Nav() {
  const [open, setOpen] = useState(false);
  const close = () => setOpen(false);

  return (
    <header className="nav">
      <div className="nav-inner">
        <a href="#top" className="nav-logo" onClick={close}>Open Call</a>
        <button
          className="nav-toggle"
          aria-expanded={open}
          aria-controls="nav-menu"
          aria-label={open ? "Close menu" : "Open menu"}
          onClick={() => setOpen((v) => !v)}
        >
          <span className={`hamburger ${open ? "open" : ""}`} />
        </button>
        <nav id="nav-menu" className={`nav-menu ${open ? "open" : ""}`} aria-label="Main">
          <ul>
            {links.map((l) => (
              <li key={l.href}>
                <a href={l.href} onClick={close}>{l.label}</a>
              </li>
            ))}
          </ul>
        </nav>
      </div>
    </header>
  );
}
'@

# ---------- src/components/Hero.jsx ----------
Write-TextFile "src\components\Hero.jsx" @'
export default function Hero() {
  return (
    <section id="top" className="hero">
      <div className="container">
        <p className="hero-eyebrow">Open Call - Dancers &amp; Actors</p>
        <h1>Lorem ipsum dolor sit amet, consectetur adipiscing elit.</h1>
        <p className="hero-sub">
          Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.
          Ut enim ad minim veniam, quis nostrud exercitation.
        </p>
        <a href="#apply" className="btn btn-primary">Apply now</a>
      </div>
    </section>
  );
}
'@

# ---------- src/components/About.jsx ----------
Write-TextFile "src\components\About.jsx" @'
import { useCallback, useRef, useState } from "react";
import VideoOverlay from "./VideoOverlay.jsx";

export default function About() {
  const [open, setOpen] = useState(false);
  const triggerRef = useRef(null);

  const close = useCallback(() => {
    setOpen(false);
    requestAnimationFrame(() => triggerRef.current?.focus());
  }, []);

  return (
    <section id="about" className="section">
      <div className="container about-grid">
        <div className="about-copy">
          <h2>About the project</h2>
          <p>
            Lorem ipsum dolor sit amet, consectetur adipiscing elit. Sed do
            eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim
            ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut
            aliquip ex ea commodo consequat.
          </p>
          <p>
            Duis aute irure dolor in reprehenderit in voluptate velit esse
            cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat
            cupidatat non proident, sunt in culpa qui officia deserunt mollit
            anim id est laborum.
          </p>
        </div>

        <button
          ref={triggerRef}
          type="button"
          className="video-thumb"
          onClick={() => setOpen(true)}
          aria-label="Play the project video"
        >
          <img
            src="/video-thumb.svg"
            alt=""
            className="video-thumb-img"
            width="1200"
            height="800"
            loading="lazy"
            decoding="async"
          />
          <span className="video-thumb-play" aria-hidden="true" />
        </button>
      </div>

      {open && <VideoOverlay src="/project-video.mp4" onClose={close} />}
    </section>
  );
}
'@

# ---------- src/components/VideoOverlay.jsx ----------
Write-TextFile "src\components\VideoOverlay.jsx" @'
import { useCallback, useEffect, useRef, useState } from "react";

export default function VideoOverlay({ src, onClose }) {
  const videoRef = useRef(null);
  const overlayRef = useRef(null);
  const [exiting, setExiting] = useState(false);
  const closeTimer = useRef(null);
  const exitingRef = useRef(false);

  const beginClose = useCallback(() => {
    if (exitingRef.current) return;
    exitingRef.current = true;
    setExiting(true);
    const reduce = window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;
    closeTimer.current = setTimeout(onClose, reduce ? 0 : 600);
  }, [onClose]);

  useEffect(() => {
    const prevOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";

    const onKey = (e) => {
      if (e.key === "Escape") beginClose();
    };
    document.addEventListener("keydown", onKey);

    const raf = requestAnimationFrame(() => overlayRef.current?.focus());

    return () => {
      document.body.style.overflow = prevOverflow;
      document.removeEventListener("keydown", onKey);
      cancelAnimationFrame(raf);
    };
  }, [beginClose]);

  useEffect(() => {
    return () => {
      if (closeTimer.current) clearTimeout(closeTimer.current);
    };
  }, []);

  useEffect(() => {
    const v = videoRef.current;
    if (!v) return;
    const p = v.play();
    if (p && typeof p.catch === "function") p.catch(() => {});
  }, []);

  const handleOverlayClick = (e) => {
    if (e.target === overlayRef.current) beginClose();
  };

  const handleVideoClick = (e) => {
    e.stopPropagation();
    const v = e.currentTarget;
    if (v.paused) v.play().catch(() => {});
    else v.pause();
  };

  return (
    <div
      ref={overlayRef}
      className={`video-overlay ${exiting ? "exiting" : ""}`}
      role="dialog"
      aria-modal="true"
      aria-label="Project video"
      tabIndex={-1}
      onClick={handleOverlayClick}
    >
      <video
        ref={videoRef}
        className="video-overlay-player"
        src={src}
        playsInline
        onClick={handleVideoClick}
        onEnded={beginClose}
      />
    </div>
  );
}
'@

# ---------- src/components/Audition.jsx ----------
Write-TextFile "src\components\Audition.jsx" @'
import { useEffect, useRef, useState } from "react";

// Audio asset paths (files live in /public/audio/).
const START_AUDIO = "/audio/StartAudition.mp3";
const END_AUDIO = "/audio/EndAudition.mp3";
const SET_A = [
  "/audio/a1.mp3",
  "/audio/a2.mp3",
  "/audio/a3.mp3",
];
const SET_B = [
  "/audio/b1.mp3",
  "/audio/b2.mp3",
  "/audio/b3.mp3",
];

// Timing constants (milliseconds) — per the locked spec.
const GAP_MS = 300;                 // gap between A and B
const PRE_WAIT_MS = 30_000;         // 30s wait after StartAudition ends
const CAP_MS = 180_000;             // 3:00 cap
const EXTENDED_CAP_MS = 200_000;    // 3:20 extended cap
const END_PRELOAD_AT_MS = 160_000;  // 2:40 mark (preload EndAudition)
const LAST_B_WINDOW_MS = 5_000;     // 5s rule
const INTERVAL_MIN_MS = 15_000;     // interval lower bound
const INTERVAL_MAX_MS = 60_000;     // interval upper bound

const randInt = (min, max) => Math.floor(Math.random() * (max - min + 1)) + min;
const pick = (arr) => arr[Math.floor(Math.random() * arr.length)];

export default function Audition() {
  const [active, setActive] = useState(false);

  // Mutable runtime state in a ref so it never triggers renders.
  const runtime = useRef(null);
  const startAudioRef = useRef(null);

  // Preload StartAudition on mount; cleanup on unmount.
  useEffect(() => {
    const s = new Audio();
    s.preload = "auto";
    s.src = START_AUDIO;
    s.load();
    startAudioRef.current = s;

    return () => {
      stop();
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Tab switch / visibility hidden => hard stop.
  useEffect(() => {
    const onVisibility = () => {
      if (document.visibilityState === "hidden") stop();
    };
    document.addEventListener("visibilitychange", onVisibility);
    return () => document.removeEventListener("visibilitychange", onVisibility);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  function clearTimers(rt) {
    if (!rt) return;
    for (const id of rt.timers) clearTimeout(id);
    rt.timers.clear();
  }

  function stopAudio(rt) {
    if (!rt) return;
    rt.generation++;
    clearTimers(rt);
    if (rt.currentAudio) {
      try {
        rt.currentAudio.pause();
        rt.currentAudio.onended = null;
        rt.currentAudio.currentTime = 0;
      } catch {}
    }
    rt.currentAudio = null;
    rt.inFlight = false;
    rt.active = false;
  }

  function stop() {
    stopAudio(runtime.current);
    runtime.current = null;
    setActive(false);
  }

  function preload(url) {
    const a = new Audio();
    a.preload = "auto";
    a.src = url;
    a.load();
    return a;
  }

  function schedule(fn, ms, rt) {
    const id = setTimeout(() => {
      rt.timers.delete(id);
      if (rt.generation !== runtime.current?.generation) return;
      fn();
    }, ms);
    rt.timers.add(id);
  }

  function scheduleEndPreload(rt) {
    schedule(() => {
      if (!rt.endAudio) rt.endAudio = preload(END_AUDIO);
    }, END_PRELOAD_AT_MS, rt);
  }

  function scheduleCap(rt) {
    schedule(() => {
      const now = performance.now();
      const pairInFlight = rt.inFlight;
      const lastBRecently =
        rt.lastBEndedAt && now - rt.lastBEndedAt <= LAST_B_WINDOW_MS;

      if (pairInFlight || lastBRecently) {
        rt.extended = true;
        const remaining = EXTENDED_CAP_MS - (now - rt.capStart);
        schedule(() => finish(rt), Math.max(0, remaining), rt);
      } else {
        finish(rt);
      }
    }, CAP_MS, rt);
  }

  function playPair(rt, a, b) {
    rt.currentAudio = a;
    rt.inFlight = true;
    a.onended = () => {
      if (rt.generation !== runtime.current?.generation) return;
      rt.inFlight = true; // gap counts as in-flight
      schedule(() => {
        rt.currentAudio = b;
        rt.inFlight = true;
        b.onended = () => {
          if (rt.generation !== runtime.current?.generation) return;
          rt.lastBEndedAt = performance.now();
          rt.inFlight = false;
          // Preload next pair in parallel with the interval wait.
          rt.nextA = preload(pick(SET_A));
          rt.nextB = preload(pick(SET_B));
          if (rt.extended) return; // no further pair after extension
          const wait = randInt(INTERVAL_MIN_MS, INTERVAL_MAX_MS);
          schedule(() => playPair(rt, rt.nextA, rt.nextB), wait, rt);
        };
        b.play().catch(() => {});
      }, GAP_MS, rt);
    };
    a.play().catch(() => {});
  }

  function finish(rt) {
    rt.inFlight = false;
    const endAudio = rt.endAudio || preload(END_AUDIO);
    rt.endAudio = endAudio;
    rt.currentAudio = endAudio;
    endAudio.currentTime = 0;
    endAudio.onended = () => {
      if (rt.generation !== runtime.current?.generation) return;
      resetAfterEnd();
    };
    endAudio.play().catch(() => {
      resetAfterEnd();
    });
  }

  function resetAfterEnd() {
    stopAudio(runtime.current);
    runtime.current = null;
    setActive(false);
  }

  function start() {
    if (runtime.current) return;
    const rt = {
      generation: 0,
      timers: new Set(),
      currentAudio: null,
      inFlight: false,
      active: true,
      capStart: 0,
      extended: false,
      lastBEndedAt: 0,
      endAudio: null,
      nextA: null,
      nextB: null,
    };
    runtime.current = rt;
    setActive(true);

    // Preload first pair immediately (parallel with StartAudition).
    rt.nextA = preload(pick(SET_A));
    rt.nextB = preload(pick(SET_B));

    // Play StartAudition, then begin the cap and pre-wait.
    const startAudio = startAudioRef.current;
    startAudio.currentTime = 0;
    startAudio.onended = () => {
      if (rt.generation !== runtime.current?.generation) return;
      rt.capStart = performance.now();
      scheduleCap(rt);
      scheduleEndPreload(rt);
      schedule(() => playPair(rt, rt.nextA, rt.nextB), PRE_WAIT_MS, rt);
    };
    startAudio.play().catch(() => {});
  }

  function exit() {
    stop();
  }

  return (
    <section className="section">
      <div className="container">
        <div className="audition-controls">
          <button
            type="button"
            className="btn btn-primary"
            disabled={active}
            onClick={start}
          >
            {active ? "Ongoing audition" : "Start an audition"}
          </button>
          <button
            type="button"
            className="btn btn-secondary"
            disabled={!active}
            onClick={exit}
          >
            Exit the audition
          </button>
        </div>
      </div>
    </section>
  );
}
'@

# ---------- src/components/Roles.jsx ----------
Write-TextFile "src\components\Roles.jsx" @'
const roles = [
  {
    title: "Dancers",
    body: "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.",
  },
  {
    title: "Actors",
    body: "Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.",
  },
];

export default function Roles() {
  return (
    <section id="roles" className="section section-alt">
      <div className="container">
        <h2>Who we&rsquo;re looking for</h2>
        <div className="cards">
          {roles.map((r) => (
            <article key={r.title} className="card">
              <h3>{r.title}</h3>
              <p>{r.body}</p>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}
'@

# ---------- src/components/Process.jsx ----------
Write-TextFile "src\components\Process.jsx" @'
const steps = [
  { n: "01", title: "Apply online", body: "Lorem ipsum dolor sit amet, consectetur adipiscing elit." },
  { n: "02", title: "Submit your video", body: "Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua." },
  { n: "03", title: "Audition", body: "Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris." },
];

export default function Process() {
  return (
    <section id="process" className="section">
      <div className="container">
        <h2>Audition process</h2>
        <ol className="steps">
          {steps.map((s) => (
            <li key={s.n} className="step">
              <span className="step-n">{s.n}</span>
              <h3>{s.title}</h3>
              <p>{s.body}</p>
            </li>
          ))}
        </ol>
      </div>
    </section>
  );
}
'@

# ---------- src/components/ApplicationForm.jsx ----------
Write-TextFile "src\components\ApplicationForm.jsx" @'
import { useState } from "react";

const FORMSPREE_ENDPOINT = "https://formspree.io/f/REPLACE_WITH_YOUR_ID";

const initial = {
  name: "",
  email: "",
  role: "",
  intro: "",
  videoLink: "",
  photoLink: "",
  consent: false,
};

export default function ApplicationForm() {
  const [values, setValues] = useState(initial);
  const [errors, setErrors] = useState({});
  const [status, setStatus] = useState("idle");

  const update = (field) => (e) => {
    const value = field === "consent" ? e.target.checked : e.target.value;
    setValues((v) => ({ ...v, [field]: value }));
  };

  const validate = () => {
    const e = {};
    if (!values.name.trim()) e.name = "Please enter your full name.";
    if (!values.email.trim()) {
      e.email = "Please enter your email.";
    } else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(values.email)) {
      e.email = "Please enter a valid email address.";
    }
    if (!values.role) e.role = "Please select a role.";
    if (!values.intro.trim()) e.intro = "Please introduce yourself.";
    if (!values.videoLink.trim()) {
      e.videoLink = "Please paste a link to your video.";
    } else {
      try { new URL(values.videoLink); } catch { e.videoLink = "Please enter a valid URL."; }
    }
    if (values.photoLink.trim()) {
      try { new URL(values.photoLink); } catch { e.photoLink = "Please enter a valid URL."; }
    }
    if (!values.consent) e.consent = "You must agree to be contacted.";
    return e;
  };

  const onSubmit = async (e) => {
    e.preventDefault();
    const eObj = validate();
    setErrors(eObj);
    if (Object.keys(eObj).length > 0) {
      const first = document.querySelector(`[name="${Object.keys(eObj)[0]}"]`);
      first?.focus();
      return;
    }
    setStatus("submitting");
    try {
      const res = await fetch(FORMSPREE_ENDPOINT, {
        method: "POST",
        headers: { "Content-Type": "application/json", Accept: "application/json" },
        body: JSON.stringify(values),
      });
      if (!res.ok) throw new Error("Submission failed");
      setStatus("success");
      setValues(initial);
    } catch {
      setStatus("error");
    }
  };

  if (status === "success") {
    return (
      <section id="apply" className="section section-alt">
        <div className="container narrow">
          <h2>Application received</h2>
          <p role="status" tabIndex={-1} ref={(el) => el?.focus()}>
            Thank you - we&rsquo;ll be in touch soon.
          </p>
        </div>
      </section>
    );
  }

  return (
    <section id="apply" className="section section-alt">
      <div className="container narrow">
        <h2>Apply</h2>
        <p className="form-intro">
          Fill in the form below. Tip: upload your video to YouTube as
          &ldquo;unlisted&rdquo; and paste the link.
        </p>

        <form onSubmit={onSubmit} noValidate>
          <Field label="Full name" name="name" error={errors.name}>
            <input id="name" name="name" type="text" value={values.name}
              onChange={update("name")} aria-invalid={!!errors.name}
              aria-describedby={errors.name ? "err-name" : undefined} required />
          </Field>

          <Field label="Email" name="email" error={errors.email}>
            <input id="email" name="email" type="email" value={values.email}
              onChange={update("email")} aria-invalid={!!errors.email}
              aria-describedby={errors.email ? "err-email" : undefined} required />
          </Field>

          <Field label="Role" name="role" error={errors.role}>
            <select id="role" name="role" value={values.role}
              onChange={update("role")} aria-invalid={!!errors.role}
              aria-describedby={errors.role ? "err-role" : undefined} required>
              <option value="">Select...</option>
              <option value="Dancer">Dancer</option>
              <option value="Actor">Actor</option>
            </select>
          </Field>

          <Field label="Short introduction" name="intro" error={errors.intro}>
            <textarea id="intro" name="intro" rows="4" value={values.intro}
              onChange={update("intro")} aria-invalid={!!errors.intro}
              aria-describedby={errors.intro ? "err-intro" : undefined} required />
          </Field>

          <Field label="Video link (YouTube, Vimeo, Drive...)" name="videoLink" error={errors.videoLink}>
            <input id="videoLink" name="videoLink" type="url" value={values.videoLink}
              onChange={update("videoLink")} aria-invalid={!!errors.videoLink}
              aria-describedby={errors.videoLink ? "err-videoLink" : undefined} required />
          </Field>

          <Field label="Photo or portfolio link (optional)" name="photoLink" error={errors.photoLink}>
            <input id="photoLink" name="photoLink" type="url" value={values.photoLink}
              onChange={update("photoLink")} aria-invalid={!!errors.photoLink}
              aria-describedby={errors.photoLink ? "err-photoLink" : undefined} />
          </Field>

          <Field name="consent" error={errors.consent} checkbox>
            <input id="consent" name="consent" type="checkbox" checked={values.consent}
              onChange={update("consent")} aria-invalid={!!errors.consent}
              aria-describedby={errors.consent ? "err-consent" : undefined} required />
            <label htmlFor="consent">I agree to be contacted about this audition.</label>
          </Field>

          {status === "error" && (
            <p role="alert" className="form-error">
              Something went wrong. Please try again, or email us at{" "}
              <a href="mailto:hello@example.com">hello@example.com</a>.
            </p>
          )}

          <button type="submit" className="btn btn-primary" disabled={status === "submitting"}>
            {status === "submitting" ? "Submitting..." : "Submit application"}
          </button>
        </form>
      </div>
    </section>
  );
}

function Field({ label, name, error, children, checkbox = false }) {
  if (checkbox) {
    return (
      <div className="field">
        {children}
        {error && <p id={`err-${name}`} className="field-error">{error}</p>}
      </div>
    );
  }
  return (
    <div className="field">
      <label htmlFor={name}>{label}</label>
      {children}
      {error && <p id={`err-${name}`} className="field-error">{error}</p>}
    </div>
  );
}
'@

# ---------- src/components/Footer.jsx ----------
Write-TextFile "src\components\Footer.jsx" @'
export default function Footer() {
  return (
    <footer className="footer">
      <div className="container footer-inner">
        <p>&copy; {new Date().getFullYear()} Open Call. Lorem ipsum dolor sit amet.</p>
        <p><a href="mailto:hello@example.com">hello@example.com</a></p>
      </div>
    </footer>
  );
}
'@

# ---------- src/styles.css ----------
Write-TextFile "src\styles.css" @'
:root {
  --bg: #ffffff;
  --bg-alt: #f6f7fb;
  --text: #1a1a2e;
  --muted: #5a5a7a;
  --accent: #e94560;
  --accent-dark: #c7324b;
  --border: #e2e2ec;
  --max: 1100px;
  --radius: 10px;
}

* { margin: 0; padding: 0; box-sizing: border-box; }

html { scroll-behavior: smooth; }
@media (prefers-reduced-motion: reduce) {
  html { scroll-behavior: auto; }
  * { animation: none !important; transition: none !important; }
}

body {
  font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
  color: var(--text);
  background: var(--bg);
  line-height: 1.6;
  -webkit-font-smoothing: antialiased;
}

.skip-link {
  position: absolute;
  left: -9999px;
  top: 0;
  background: var(--accent);
  color: #fff;
  padding: 0.75rem 1rem;
  z-index: 1000;
}
.skip-link:focus { left: 0; }

.container { max-width: var(--max); margin: 0 auto; padding: 0 1.5rem; }
.container.narrow { max-width: 720px; }

.nav {
  position: sticky;
  top: 0;
  z-index: 100;
  background: rgba(255,255,255,0.95);
  backdrop-filter: blur(8px);
  border-bottom: 1px solid var(--border);
}
.nav-inner {
  max-width: var(--max);
  margin: 0 auto;
  padding: 0.9rem 1.5rem;
  display: flex;
  align-items: center;
  justify-content: space-between;
}
.nav-logo {
  font-weight: 700;
  font-size: 1.1rem;
  color: var(--text);
  text-decoration: none;
}
.nav-menu ul { list-style: none; display: flex; gap: 1.5rem; }
.nav-menu a {
  color: var(--text);
  text-decoration: none;
  font-weight: 500;
  padding: 0.25rem 0;
  border-bottom: 2px solid transparent;
  transition: border-color 0.2s;
}
.nav-menu a:hover { border-bottom-color: var(--accent); }

.nav-toggle {
  display: none;
  background: none;
  border: none;
  cursor: pointer;
  padding: 0.5rem;
  width: 44px;
  height: 44px;
  position: relative;
}
.hamburger,
.hamburger::before,
.hamburger::after {
  display: block;
  width: 24px;
  height: 2px;
  background: var(--text);
  transition: transform 0.2s, opacity 0.2s;
}
.hamburger { position: relative; margin: 0 auto; }
.hamburger::before, .hamburger::after {
  content: "";
  position: absolute;
  left: 0;
}
.hamburger::before { top: -7px; }
.hamburger::after { top: 7px; }
.hamburger.open { background: transparent; }
.hamburger.open::before { transform: translateY(7px) rotate(45deg); }
.hamburger.open::after { transform: translateY(-7px) rotate(-45deg); }

@media (max-width: 768px) {
  .nav-toggle { display: block; }
  .nav-menu {
    position: absolute;
    top: 100%;
    left: 0;
    right: 0;
    background: #fff;
    border-bottom: 1px solid var(--border);
    display: none;
  }
  .nav-menu.open { display: block; }
  .nav-menu ul {
    flex-direction: column;
    gap: 0;
    padding: 0.5rem 1.5rem 1rem;
  }
  .nav-menu li { border-bottom: 1px solid var(--border); }
  .nav-menu li:last-child { border-bottom: none; }
  .nav-menu a { display: block; padding: 0.9rem 0; border: none; }
}

.hero {
  background: linear-gradient(135deg, #1a1a2e 0%, #2d2d54 100%);
  color: #fff;
  padding: 6rem 0 5rem;
}
.hero-eyebrow {
  text-transform: uppercase;
  letter-spacing: 0.15em;
  font-size: 0.8rem;
  color: var(--accent);
  margin-bottom: 1rem;
  font-weight: 600;
}
.hero h1 {
  font-size: clamp(2rem, 5vw, 3.25rem);
  line-height: 1.15;
  margin-bottom: 1.25rem;
  max-width: 20ch;
}
.hero-sub {
  font-size: 1.1rem;
  color: #c9c9e0;
  max-width: 55ch;
  margin-bottom: 2rem;
}

.btn {
  display: inline-block;
  padding: 0.85rem 1.75rem;
  border-radius: var(--radius);
  font-weight: 600;
  text-decoration: none;
  border: none;
  cursor: pointer;
  font-size: 1rem;
  transition: transform 0.15s, background 0.15s;
}
.btn-primary { background: var(--accent); color: #fff; }
.btn-primary:hover { background: var(--accent-dark); transform: translateY(-1px); }
.btn-primary:disabled { opacity: 0.6; cursor: not-allowed; transform: none; }

.btn-secondary {
  background: #fff;
  color: var(--text);
  border: 1px solid var(--border);
}
.btn-secondary:hover:not(:disabled) {
  border-color: var(--accent);
  color: var(--accent);
}
.btn-secondary:disabled {
  opacity: 0.5;
  cursor: not-allowed;
}

.audition-controls {
  display: flex;
  gap: 1rem;
  flex-wrap: wrap;
  align-items: center;
}

.section { padding: 4.5rem 0; }
.section-alt { background: var(--bg-alt); }
.section h2 {
  font-size: clamp(1.5rem, 3vw, 2rem);
  margin-bottom: 1.5rem;
  color: var(--text);
}
.section p { color: var(--muted); margin-bottom: 1rem; max-width: 65ch; }

.cards {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(260px, 1fr));
  gap: 1.5rem;
  margin-top: 2rem;
}
.card {
  background: #fff;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  padding: 1.75rem;
}
.card h3 { margin-bottom: 0.75rem; font-size: 1.2rem; }
.card p { margin: 0; }

.steps {
  list-style: none;
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
  gap: 1.5rem;
  margin-top: 2rem;
}
.step { border-left: 3px solid var(--accent); padding-left: 1.25rem; }
.step-n {
  display: block;
  font-weight: 700;
  color: var(--accent);
  margin-bottom: 0.4rem;
  font-size: 0.9rem;
}
.step h3 { margin-bottom: 0.4rem; font-size: 1.1rem; }
.step p { margin: 0; }

.form-intro { margin-bottom: 2rem; }
.field { margin-bottom: 1.25rem; }
.field label {
  display: block;
  font-weight: 600;
  margin-bottom: 0.4rem;
  font-size: 0.95rem;
}
.field input[type="text"],
.field input[type="email"],
.field input[type="url"],
.field select,
.field textarea {
  width: 100%;
  padding: 0.75rem;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  font-size: 1rem;
  font-family: inherit;
  background: #fff;
  color: var(--text);
  transition: border-color 0.15s, box-shadow 0.15s;
}
.field input:focus,
.field select:focus,
.field textarea:focus {
  outline: none;
  border-color: var(--accent);
  box-shadow: 0 0 0 3px rgba(233,69,96,0.15);
}
.field input[aria-invalid="true"],
.field select[aria-invalid="true"],
.field textarea[aria-invalid="true"] { border-color: var(--accent); }
.field-error {
  color: var(--accent-dark);
  font-size: 0.85rem;
  margin-top: 0.4rem;
  font-weight: 500;
}
.field input[type="checkbox"] {
  width: 1.15rem;
  height: 1.15rem;
  margin-right: 0.5rem;
  vertical-align: middle;
  accent-color: var(--accent);
}
.field input[type="checkbox"] + label {
  display: inline;
  font-weight: 500;
  margin-bottom: 0;
}
.form-error {
  background: #fde8ec;
  color: #8a1c2e;
  padding: 0.9rem 1rem;
  border-radius: var(--radius);
  margin-bottom: 1.25rem;
  font-size: 0.95rem;
}
.form-error a { color: #8a1c2e; font-weight: 600; }

.footer {
  background: #1a1a2e;
  color: #c9c9e0;
  padding: 2.5rem 0;
  margin-top: 0;
}
.footer-inner {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  gap: 1rem;
  font-size: 0.9rem;
}
.footer a { color: #fff; text-decoration: none; }
.footer a:hover { text-decoration: underline; }

@media (max-width: 600px) {
  .hero { padding: 4rem 0 3rem; }
  .section { padding: 3rem 0; }
  .footer-inner { flex-direction: column; }
}

/* =====================================================================
   About section video thumbnail + fullscreen video overlay
   ===================================================================== */

.about-grid {
  display: grid;
  grid-template-columns: 1fr;
  gap: 2rem;
}

@media (min-width: 641px) {
  .about-grid {
    grid-template-columns: 1fr calc(100% / 6);
    column-gap: calc(100% / 8);
    align-items: start;
  }
}

.video-thumb {
  position: relative;
  display: block;
  width: 100%;
  padding: 0;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: #000;
  cursor: pointer;
  overflow: hidden;
  aspect-ratio: 3 / 4;
}

.video-thumb-img {
  display: block;
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.video-thumb-play {
  position: absolute;
  inset: 50% auto auto 50%;
  width: 44px;
  height: 44px;
  transform: translate(-50%, -50%);
  border-radius: 50%;
  background: rgba(233, 69, 96, 0.92);
  box-shadow: 0 4px 14px rgba(0, 0, 0, 0.35);
}
.video-thumb-play::after {
  content: "";
  position: absolute;
  top: 50%;
  left: 54%;
  transform: translate(-50%, -50%);
  border-style: solid;
  border-width: 9px 0 9px 14px;
  border-color: transparent transparent transparent #fff;
}

@media (max-width: 640px) {
  .about-grid {
    grid-template-columns: 1fr;
  }
  .video-thumb {
    aspect-ratio: 16 / 9;
    margin-top: 0.5rem;
  }
}

.video-overlay {
  position: fixed;
  inset: 0;
  z-index: 1000;
  display: flex;
  align-items: center;
  justify-content: center;
  background: transparent;
  outline: none;
}

.video-overlay::before {
  content: "";
  position: absolute;
  inset: 0;
  background: #000;
  opacity: 0;
  transition: opacity 0.6s ease;
  animation: overlay-in 0.8s ease forwards;
  z-index: 0;
}
@keyframes overlay-in {
  to { opacity: 0.8; }
}
.video-overlay.exiting::before {
  animation: none;
  opacity: 0;
}

.video-overlay-player {
  position: relative;
  z-index: 1;
  max-width: 100vw;
  max-height: 100vh;
  width: auto;
  height: auto;
  display: block;
  background: #000;
  cursor: pointer;
  opacity: 1;
}

@media (prefers-reduced-motion: reduce) {
  .video-overlay::before { animation: none; opacity: 0.8; transition: none; }
  .video-overlay.exiting::before { transition: none; opacity: 0; }
}
'@

# ---------- SPEC.md ----------
Write-TextFile "SPEC.md" @'
# Website Specification - Open Call Audition Page

## 1. Overview
A single-page website publishing an open call for dancers and actors to
audition for a project. MVP uses placeholder (lorem ipsum) content to
validate the form interactivity end-to-end.

## 2. Goals
- Communicate the project clearly.
- Make it effortless for visitors to apply.
- Ship a fast, accessible, SEO-friendly static site for free.
- Keep the MVP small: prove the form works before adding real content.

## 3. Site Structure (Single Page, One Scroll)
Header/Nav -> Hero -> About -> Roles -> Process -> Application Form -> Footer

## 4. Functional Requirements
### 4.1 Responsive Navigation
- Desktop/laptop: horizontal nav with anchor links.
- Tablet/smartphone: hamburger menu toggling a vertical menu.
- Smooth scroll; keyboard-accessible; `aria-expanded` on toggle.

### 4.2 Application Form
Fields: full name, email, role (dancer/actor), short introduction,
video link (URL), optional photo/portfolio link, consent checkbox.
- Client-side validation with inline errors.
- Submit via Formspree (free plan).
- Success and failure states.
- Accessible: labels, errors announced, focus management.

### 4.3 File Uploads - Out of Scope for MVP
Formspree free plan does not support file uploads. Applicants provide
links to video/photos hosted elsewhere.

### 4.4 About-section video overlay
- A thumbnail button in the About section opens a fullscreen video overlay.
- Desktop/tablet (>=641px): thumbnail is a narrow vertical stripe
  (1/6 of container width) positioned on the right with a 1/8-width right
  gutter.
- Smartphone (<=640px): thumbnail is a horizontal stripe below the About
  copy, spanning left margin to right margin.
- Click thumbnail: backdrop fades to 80% black over 0.8s; video plays with
  sound, centered, at its intrinsic aspect ratio, never upscaled past its
  original resolution.
- Click video: toggles play/pause. Does not exit.
- Click backdrop / press Escape / video ends: backdrop fades out over 0.6s,
  then overlay unmounts.
- Body scroll locked while open; focus moves into overlay and returns to
  the thumbnail on close; reduced-motion users get instant transitions.

### 4.5 Audition audio feature
A route-scoped audio component at #/audition that plays random pairs of
audio clips in a loop for a 3-minute audition window, bracketed by fixed
StartAudition and EndAudition clips.

Assets (in /public/audio/):
- Set A: clips a1..aN (each max 2s).
- Set B: clips b1..bM (each max 2s).
- Fixed: StartAudition, EndAudition.
- Same clip may repeat in the next pair.

State machine:
  idle -> startAudio (<StartAudition>) -> preWait30
  -> loop: playA -> gap(0.3s) -> playB -> intervalWait(15..60s)
  -> endAudio (<EndAudition>) -> idle

Sequence:
1. Click "Start an audition" -> button becomes "Ongoing audition",
   "Exit the audition" enables.
2. Preload first pair in parallel with <StartAudition>.
3. Play <StartAudition>.
4. When <StartAudition> ends: start 3-minute cap timer; begin 30s wait.
5. After 30s: pick random a in A, random b in B (uniform).
   Play a -> 0.3s gap -> play b -> uniform integer 15..60s wait -> repeat.
6. On b 'ended': begin preloading next pair in parallel with the wait.
7. At the 3:00 cap mark (measured from end of <StartAudition>):
   - If any audio from the current pair or the 0.3s gap is in flight
     (A playing / gap / B playing), OR the last B ended <=5s before 3:00:
     -> extend cap to 3:20; schedule NO further pair.
   - Otherwise: hard-stop at 3:00 and proceed to <EndAudition>.
   - Extension is a single one-shot; no chaining.
8. At cap expiry (3:00 or 3:20), play <EndAudition> to completion
   (<EndAudition> is not subject to the cap).
9. On <EndAudition> 'ended' (or on manual exit): reset to idle.

Hard-stop transitions to idle (NO <EndAudition>) from ANY state on:
- Manual click of "Exit the audition"
- visibilitychange to 'hidden' (tab switch, app switch, lock screen)
- Component unmount (route navigation away)
- Page reload (handled naturally by the browser)

<EndAudition> plays ONLY on natural cap expiry, never on hard-stops.
The Exit button CAN interrupt <EndAudition> playback (hard-stop, reset).

UX:
- Route: #/audition. Unmount = hard-stop (route navigation away).
- Button 1: idle -> "Start an audition" (enabled);
            non-idle -> "Ongoing audition" (disabled).
- Button 2: idle -> "Exit the audition" (disabled);
            non-idle -> "Exit the audition" (enabled; can interrupt
            <EndAudition>).
- Nothing persists across reloads; no cross-tab coordination.

Preloading:
- <StartAudition>: on mount (site load).
- First pair: on "Start an audition" click, parallel with <StartAudition>.
- Next pair: on B 'ended', parallel with 15..60s wait.
- <EndAudition>: at the 2:40 cap mark (40s before 3:00).
- If a clip is still loading when it must play, play anyway.

Randomness: uniform; integer interval in [15, 60] inclusive.
Audio: system default volume; no fades; 0.3s gap between A and B;
       no overlap; no normalization.

Cleanup (used by Exit, visibility hidden, unmount):
- Clear all timers.
- Pause and reset current audio element.
- Invalidate in-flight callbacks (generation token) so a late 'ended'
  or timeout cannot resurrect the loop.
- Reset state to idle; re-enable Start, disable Exit.
- Remove visibilitychange listener (on unmount).

## 5. Non-Functional Requirements
- Hosted on GitHub Pages (free), form backend Formspree free plan.
- SEO basics: title, description, Open Graph, Twitter card, semantic HTML.
- Performance: Vite + React, code splitting, optimized images.
- Accessibility: WCAG AA contrast, keyboard operability, reduced motion.

## 6. Tech Stack
React (Vite) - plain CSS - Formspree - GitHub Pages - GitHub Actions.

## 7. Out of Scope (MVP)
Direct file uploads, blog/CMS, i18n, accounts, payments, comments.

## 8. Success Criteria
Deploys to GitHub Pages over HTTPS; nav works at all breakpoints;
test submission reaches Formspree inbox; success/error states display;
Lighthouse perf/a11y/SEO >= 90; video overlay opens/closes with correct
transitions and interaction behavior; audition audio feature follows the
state machine above end-to-end.
'@

# ---------- Done ----------
Write-Host ""
Write-Host "OK: Files created in $Target" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. npm install"
Write-Host "  2. Add your audio assets to public\audio\ (see README.txt inside)."
Write-Host "  3. npm run dev            # preview at http://localhost:5173"
Write-Host "  4. Edit src\components\ApplicationForm.jsx -> replace"
Write-Host "     REPLACE_WITH_YOUR_ID with your Formspree endpoint."
Write-Host "  5. Edit vite.config.js base if this is a project site:"
Write-Host "     base: '/<repo-name>/' instead of '/'"
Write-Host "     (also prefix /audio/ paths in Audition.jsx with import.meta.env.BASE_URL)"
Write-Host "  6. Edit index.html: replace yourusername and [Project Name]."
Write-Host "  7. git init; git add .; git commit -m 'Initial MVP'"
Write-Host "  8. Push to GitHub (branch main)."
Write-Host "  9. GitHub -> Settings -> Pages -> Source: GitHub Actions."