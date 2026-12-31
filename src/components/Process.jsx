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