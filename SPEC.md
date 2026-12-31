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