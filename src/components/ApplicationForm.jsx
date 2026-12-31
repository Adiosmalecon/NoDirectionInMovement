import { useState } from "react";

const FORMSPREE_ENDPOINT = "https://formspree.io/f/mzegwdge";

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