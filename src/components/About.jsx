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
            src={`${import.meta.env.BASE_URL}video-thumb.svg`}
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

      {open && <VideoOverlay src={`${import.meta.env.BASE_URL}project-video.mp4`} onClose={close} />}
    </section>
  );
}