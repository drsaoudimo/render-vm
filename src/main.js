// Small progressive-enhancement touches for the static site.
// The site is fully functional without JS; this only adds polish.

document.addEventListener("DOMContentLoaded", () => {
  // Smooth-scroll for in-page anchor links (respecting reduced motion).
  const reduceMotion = window.matchMedia(
    "(prefers-reduced-motion: reduce)"
  ).matches;

  document.querySelectorAll('a[href^="#"]').forEach((link) => {
    link.addEventListener("click", (event) => {
      const id = link.getAttribute("href");
      if (!id || id === "#") return;
      const target = document.querySelector(id);
      if (!target) return;
      event.preventDefault();
      target.scrollIntoView({
        behavior: reduceMotion ? "auto" : "smooth",
        block: "start",
      });
    });
  });

  // Reveal-on-scroll for cards and sections.
  if (!reduceMotion && "IntersectionObserver" in window) {
    const observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add("is-visible");
            observer.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.12 }
    );
    document
      .querySelectorAll(".card, .section, .note")
      .forEach((el) => observer.observe(el));
  } else {
    document
      .querySelectorAll(".card, .section, .note")
      .forEach((el) => el.classList.add("is-visible"));
  }
});
