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