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