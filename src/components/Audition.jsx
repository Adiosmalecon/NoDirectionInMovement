import { useEffect, useRef, useState } from "react";

// Audio asset paths (files live in /public/audio/).
const BASE = import.meta.env.BASE_URL;
const START_AUDIO = `${BASE}audio/StartAudition.mp3`;
const END_AUDIO = `${BASE}audio/EndAudition.mp3`;
const SET_A = [
  `${BASE}audio/a1.mp3`,
  `${BASE}audio/a2.mp3`,
  `${BASE}audio/a3.mp3`,
];
const SET_B = [
  `${BASE}audio/b1.mp3`,
  `${BASE}audio/b2.mp3`,
  `${BASE}audio/b3.mp3`,
];

// Timing constants (milliseconds) â€” per the locked spec.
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
