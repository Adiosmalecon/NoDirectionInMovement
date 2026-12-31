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