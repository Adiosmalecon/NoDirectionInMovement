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