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