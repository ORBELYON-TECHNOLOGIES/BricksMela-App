// Minimal public website (SRS WEB-01): legal pages, grievance officer and
// account deletion. All text is set with textContent, never innerHTML, so
// nothing from the network can inject markup.
(() => {
  'use strict';
  const { apiBase, turnstileSiteKey, playStoreUrl } = window.BM_CONFIG;

  const $ = (selector) => document.querySelector(selector);
  const el = (tag, className, text) => {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text !== undefined) node.textContent = text;
    return node;
  };

  async function api(path, options = {}) {
    const response = await fetch(apiBase + path, {
      ...options,
      headers: { Accept: 'application/json', 'Content-Type': 'application/json', ...(options.headers ?? {}) },
    });
    const body = await response.json().catch(() => ({}));
    if (!response.ok) {
      const error = new Error(body?.error?.message ?? 'Something went wrong. Please try again.');
      error.status = response.status;
      throw error;
    }
    return body;
  }

  const formatDate = (iso) =>
    new Date(iso).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'Asia/Kolkata' });

  // Legal documents are versioned and published by the Super Admin, so the
  // page always shows the current approved text.
  async function renderLegal(root) {
    const status = $('#status');
    try {
      const doc = await api('/legal/' + encodeURIComponent(root.dataset.legal));
      document.title = `${doc.title} | BricksMela`;
      $('#title').textContent = doc.title;
      $('#version').textContent = `Version ${doc.version}, published ${formatDate(doc.publishedAt)}`;
      for (const section of doc.sections ?? []) {
        root.append(el('h2', '', section.heading), el('p', '', section.body));
      }
      status.remove();
    } catch (error) {
      status.textContent = 'We could not load this page. Please check your connection and try again.';
      status.classList.add('error');
    }
  }

  async function renderGrievance(root) {
    const status = $('#status');
    try {
      const config = await api('/config');
      root.append(
        el('p', 'lead', config.grievanceOfficerName || 'To be announced'),
        el('p', '', config.grievanceOfficerEmail || config.supportEmail || 'support@bricksmela.com'),
      );
      status.remove();
    } catch (error) {
      status.textContent = 'We could not load this page. Please try again.';
      status.classList.add('error');
    }
  }

  // Account deletion on the web (DATA-02, Google Play policy): an email code
  // confirms the request; Turnstile protects the form from abuse.
  function setUpDeletion(form) {
    const message = $('#message');
    const codeRow = $('#code-row');
    const button = form.querySelector('button');
    let codeSent = false;
    let turnstileToken = '';

    if (turnstileSiteKey && window.turnstile) {
      window.turnstile.render('#turnstile', { sitekey: turnstileSiteKey, callback: (token) => (turnstileToken = token) });
    }
    const show = (text, kind) => {
      message.textContent = text;
      message.className = 'notice ' + kind;
      message.hidden = false;
    };

    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      if (button.disabled) return;
      const email = form.email.value.trim().toLowerCase();
      button.disabled = true;
      try {
        if (!codeSent) {
          await api('/account-deletion/request', {
            method: 'POST',
            body: JSON.stringify({ email, turnstileToken }),
          });
          codeSent = true;
          form.email.readOnly = true;
          codeRow.hidden = false;
          form.code.required = true;
          form.code.focus();
          button.textContent = 'Delete my account';
          show('If an account exists for this email, we have sent it a 6-digit code valid for 10 minutes.', 'info');
        } else {
          await api('/account-deletion/confirm', { method: 'POST', body: JSON.stringify({ email, code: form.code.value.trim() }) });
          form.hidden = true;
          show('Your account has been deleted. Personal data is removed or anonymised within 30 days.', 'success');
        }
      } catch (error) {
        show(error.status === 429 ? 'Too many attempts. Please wait a moment and try again.' : error.message, 'error');
      } finally {
        button.disabled = false;
      }
    });
  }

  for (const link of document.querySelectorAll('[data-play]')) link.href = playStoreUrl;
  const legal = $('[data-legal]');
  if (legal) renderLegal(legal);
  const grievance = $('[data-grievance]');
  if (grievance) renderGrievance(grievance);
  const deletion = $('#deletion-form');
  if (deletion) setUpDeletion(deletion);
})();
