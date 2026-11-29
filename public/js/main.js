// KBClean — interactions du site
(() => {
  const body = document.body;
  const header = document.querySelector('.site-header');
  const toggle = document.querySelector('.nav-toggle');
  const nav = document.getElementById('nav');

  // Année du pied de page
  const year = document.getElementById('year');
  if (year) year.textContent = new Date().getFullYear();

  // Ombre de l'en-tête au défilement
  const onScroll = () => header && header.classList.toggle('is-scrolled', window.scrollY > 8);
  onScroll();
  window.addEventListener('scroll', onScroll, { passive: true });

  // Menu mobile
  if (toggle && nav) {
    const close = () => { body.classList.remove('nav-open'); toggle.setAttribute('aria-expanded', 'false'); };
    toggle.addEventListener('click', () => {
      const open = body.classList.toggle('nav-open');
      toggle.setAttribute('aria-expanded', String(open));
    });
    nav.querySelectorAll('a').forEach(a => a.addEventListener('click', close));
    document.addEventListener('keydown', e => { if (e.key === 'Escape') close(); });
  }

  // Apparition au défilement
  const reveals = document.querySelectorAll('.reveal');
  if ('IntersectionObserver' in window) {
    const io = new IntersectionObserver(entries => {
      entries.forEach(en => { if (en.isIntersecting) { en.target.classList.add('is-visible'); io.unobserve(en.target); } });
    }, { threshold: 0.12, rootMargin: '0px 0px -40px 0px' });
    reveals.forEach(el => io.observe(el));
  } else {
    reveals.forEach(el => el.classList.add('is-visible'));
  }

  // Lien actif dans le menu
  const links = nav ? [...nav.querySelectorAll('a[href^="#"]:not(.btn)')] : [];
  const sections = links.map(a => document.querySelector(a.getAttribute('href'))).filter(Boolean);
  if (sections.length && 'IntersectionObserver' in window) {
    const spy = new IntersectionObserver(entries => {
      entries.forEach(en => {
        if (en.isIntersecting) {
          links.forEach(a => a.classList.toggle('is-active', a.getAttribute('href') === '#' + en.target.id));
        }
      });
    }, { rootMargin: '-45% 0px -50% 0px' });
    sections.forEach(s => spy.observe(s));
  }

  // Formulaire de contact
  const form = document.getElementById('contact-form');
  if (!form) return;
  const status = form.querySelector('.form-status');
  const submit = form.querySelector('button[type="submit"]');
  const emailRe = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

  const setError = (input, bad) => {
    const field = input.closest('.field');
    if (field) field.classList.toggle('has-error', bad);
    input.setAttribute('aria-invalid', bad ? 'true' : 'false');
  };

  form.addEventListener('input', e => {
    if (e.target.closest('.field.has-error')) setError(e.target, false);
  });

  form.addEventListener('submit', async e => {
    e.preventDefault();
    status.className = 'form-status';
    status.textContent = '';

    const el = form.elements;
    const data = Object.fromEntries(new FormData(form).entries());
    data.consent = el.consent.checked;

    const checks = [
      [el.namedItem('name'), (data.name || '').trim().length >= 2],
      [el.namedItem('email'), emailRe.test((data.email || '').trim())],
      [el.namedItem('message'), (data.message || '').trim().length >= 5],
    ];
    let firstBad = null;
    checks.forEach(([input, ok]) => { setError(input, !ok); if (!ok && !firstBad) firstBad = input; });
    if (firstBad) {
      status.classList.add('err');
      status.textContent = 'Veuillez vérifier les champs en rouge.';
      firstBad.focus();
      return;
    }
    if (!data.consent) {
      status.classList.add('err');
      status.textContent = 'Veuillez cocher la case de consentement.';
      el.consent.focus();
      return;
    }

    submit.disabled = true;
    const label = submit.innerHTML;
    submit.textContent = 'Envoi en cours…';
    try {
      const res = await fetch('/api/contact', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(data),
      });
      const out = await res.json().catch(() => ({}));
      if (!res.ok || !out.ok) throw new Error(out.error || 'Envoi impossible.');
      form.innerHTML = `
        <div class="form-success">
          <div class="ico"><svg><use href="#i-check"/></svg></div>
          <h3>Merci, votre message est bien reçu!</h3>
          <p>Un membre de l'équipe KBClean vous recontactera très bientôt.</p>
        </div>`;
    } catch (err) {
      status.classList.add('err');
      status.textContent = err.message + ' Réessayez ou appelez-nous.';
      submit.disabled = false;
      submit.innerHTML = label;
    }
  });
})();
