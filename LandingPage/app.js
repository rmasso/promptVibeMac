/* ─── PromptVibe Landing Page — app.js ──────────────────────────────
   Handles:
   • Hero stagger entrance (on load)
   • Scroll-triggered stagger for all sections
   • Smooth nav background on scroll
   • Typewriter cycling on hero heading
   ──────────────────────────────────────────────────────────────────── */

(function () {
  'use strict';

  /* ── 1. Hero entrance stagger ─────────────────────────────────────── */
  function triggerHeroEntrance() {
    const heroEls = document.querySelectorAll('.hero .stagger-0, .hero .stagger-1, .hero .stagger-2, .hero .stagger-3, .hero .stagger-4, .hero .stagger-5');
    // Small pause so browser paint is done
    setTimeout(() => {
      heroEls.forEach(el => el.classList.add('visible'));
    }, 60);
  }

  /* ── 2. Intersection Observer — scroll stagger ────────────────────── */
  function initScrollStagger() {
    const targets = document.querySelectorAll('.stagger-on-scroll');

    if (!targets.length) return;

    const observer = new IntersectionObserver((entries) => {
      entries.forEach((entry, i) => {
        if (entry.isIntersecting) {
          // Stagger delay based on sibling order within parent
          const siblings = Array.from(entry.target.parentElement.querySelectorAll('.stagger-on-scroll'));
          const idx = siblings.indexOf(entry.target);
          const delay = Math.min(idx * 65, 390); // max 6 * 65ms

          setTimeout(() => {
            entry.target.classList.add('visible');
          }, delay);

          observer.unobserve(entry.target);
        }
      });
    }, {
      threshold: 0.12,
      rootMargin: '0px 0px -40px 0px'
    });

    targets.forEach(el => observer.observe(el));
  }

  /* ── 3. Nav scroll effect ─────────────────────────────────────────── */
  function initNavScroll() {
    const nav = document.querySelector('.nav');
    if (!nav) return;

    let ticking = false;
    window.addEventListener('scroll', () => {
      if (!ticking) {
        requestAnimationFrame(() => {
          if (window.scrollY > 40) {
            nav.style.background = 'rgba(13,13,15,0.95)';
            nav.style.boxShadow = '0 1px 0 rgba(255,255,255,0.06)';
          } else {
            nav.style.background = 'rgba(13,13,15,0.8)';
            nav.style.boxShadow = 'none';
          }
          ticking = false;
        });
        ticking = true;
      }
    }, { passive: true });
  }

  /* ── 4. Typewriter cycling on hero sub ───────────────────────────── */
  function initTypewriter() {
    const el = document.querySelector('.hero-sub');
    if (!el) return;

    const phrases = [
      'turned into professional,\ncontext-rich instructions that make Cursor actually deliver.',
      'enhanced with intent, context, pitfalls, and output contract in one click.',
      'transformed into a step-by-step plan Cursor can actually execute.',
      'upgraded with the exact file paths, architecture rules, and stack knowledge Cursor needs.',
    ];

    const prefix = 'PromptVibe turns your rushed 5-word notes into ';
    let currentPhrase = 0;
    let charIndex = 0;
    let isDeleting = false;
    let pauseTimer = null;

    function tick() {
      const phrase = phrases[currentPhrase];

      if (!isDeleting && charIndex <= phrase.length) {
        el.innerHTML = prefix + '<span class="typewriter-phrase">' + phrase.slice(0, charIndex) + '<span class="cursor-blink">|</span></span>';
        charIndex++;
        if (charIndex > phrase.length) {
          isDeleting = true;
          pauseTimer = setTimeout(tick, 2400); // hold
          return;
        }
        setTimeout(tick, 22);
      } else if (isDeleting && charIndex >= 0) {
        el.innerHTML = prefix + '<span class="typewriter-phrase">' + phrase.slice(0, charIndex) + '<span class="cursor-blink">|</span></span>';
        charIndex--;
        if (charIndex < 0) {
          isDeleting = false;
          currentPhrase = (currentPhrase + 1) % phrases.length;
          charIndex = 0;
          setTimeout(tick, 300);
          return;
        }
        setTimeout(tick, 10);
      }
    }

    // Inject blink style
    const style = document.createElement('style');
    style.textContent = `
      .typewriter-phrase { color: var(--text-muted); }
      .cursor-blink {
        display: inline-block;
        width: 2px;
        color: var(--accent);
        animation: blink 1s step-end infinite;
        margin-left: 1px;
        font-weight: 300;
      }
      @keyframes blink {
        0%, 100% { opacity: 1; }
        50%       { opacity: 0; }
      }
    `;
    document.head.appendChild(style);

    // Start after hero entrance
    setTimeout(tick, 800);
  }

  /* ── 5. Particle canvas (subtle floating dots) ────────────────────── */
  function initParticles() {
    const canvas = document.createElement('canvas');
    canvas.id = 'particles';
    canvas.style.cssText = `
      position: fixed;
      inset: 0;
      pointer-events: none;
      z-index: 0;
      opacity: 0.35;
    `;
    document.body.prepend(canvas);

    const ctx = canvas.getContext('2d');
    let W, H, particles = [];

    const COLORS = ['rgba(64,217,154,', 'rgba(77,153,255,', 'rgba(168,85,247,'];

    function resize() {
      W = canvas.width  = window.innerWidth;
      H = canvas.height = window.innerHeight;
    }

    function createParticle() {
      return {
        x:    Math.random() * W,
        y:    Math.random() * H,
        r:    Math.random() * 1.6 + 0.4,
        vx:   (Math.random() - 0.5) * 0.18,
        vy:   (Math.random() - 0.5) * 0.18,
        color: COLORS[Math.floor(Math.random() * COLORS.length)],
        alpha: Math.random() * 0.5 + 0.15,
        drift: Math.random() * Math.PI * 2,
        driftSpeed: (Math.random() * 0.004 + 0.001),
      };
    }

    function init() {
      resize();
      particles = Array.from({ length: 55 }, createParticle);
    }

    function draw() {
      ctx.clearRect(0, 0, W, H);
      particles.forEach(p => {
        p.drift += p.driftSpeed;
        p.x += p.vx + Math.sin(p.drift) * 0.12;
        p.y += p.vy + Math.cos(p.drift) * 0.08;

        if (p.x < -10) p.x = W + 10;
        if (p.x > W + 10) p.x = -10;
        if (p.y < -10) p.y = H + 10;
        if (p.y > H + 10) p.y = -10;

        ctx.beginPath();
        ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2);
        ctx.fillStyle = p.color + p.alpha + ')';
        ctx.fill();
      });
      requestAnimationFrame(draw);
    }

    window.addEventListener('resize', resize, { passive: true });
    init();
    draw();
  }

  /* ── 6. Feature card hover glow tint ─────────────────────────────── */
  function initCardHover() {
    document.querySelectorAll('.feature-card').forEach((card, i) => {
      const accents = ['rgba(64,217,154,', 'rgba(77,153,255,', 'rgba(168,85,247,'];
      const color = accents[i % accents.length];
      card.addEventListener('mouseenter', () => {
        card.style.borderColor = color + '0.3)';
      });
      card.addEventListener('mouseleave', () => {
        card.style.borderColor = '';
      });
    });
  }

  /* ── 7. Smooth scroll for anchor links ─────────────────────────────── */
  function initSmoothScroll() {
    document.querySelectorAll('a[href^="#"]').forEach(a => {
      a.addEventListener('click', e => {
        const target = document.querySelector(a.getAttribute('href'));
        if (target) {
          e.preventDefault();
          target.scrollIntoView({ behavior: 'smooth', block: 'start' });
        }
      });
    });
  }

  /* ── Boot ─────────────────────────────────────────────────────────── */
  document.addEventListener('DOMContentLoaded', () => {
    triggerHeroEntrance();
    initScrollStagger();
    initNavScroll();
    initTypewriter();
    initParticles();
    initCardHover();
    initSmoothScroll();
  });

})();
