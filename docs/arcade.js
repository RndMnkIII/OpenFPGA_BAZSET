// The catalogue and <details> remain usable with scripting disabled.
(() => {
  const cards = [...document.querySelectorAll('.game-card')];
  const bar = document.getElementById('filters');
  const search = document.getElementById('search');
  const buttons = [...bar.querySelectorAll('[data-filter]')];
  const count = document.getElementById('result-count');
  const empty = document.getElementById('no-results');
  const normalise = str => str.normalize('NFKD').toLowerCase()
    .replace(/&/g, ' and ').replace(/['’]/g, '').replace(/[^a-z0-9]+/g, ' ').trim();
  const index = cards.map(card => normalise([
    card.dataset.search, ...[...card.querySelectorAll('h3, .studio, .meta, .card-genre, .description, dd, .facts, .rom-table')]
      .map(node => node.textContent)
  ].join(' ')));
  let filter = 'all';
  function apply() {
    const words = normalise(search.value).split(' ');
    let visible = 0;
    cards.forEach((card, i) => {
      const status = card.dataset.status;
      const selected = filter === 'all' || (filter === 'preview' ? status !== 'Released' : status === filter);
      card.hidden = !selected || !words.every(word => index[i].includes(word));
      if (!card.hidden) visible++;
    });
    count.textContent = visible + ' of ' + cards.length + ' projects';
    empty.hidden = visible !== 0;
    buttons.forEach(b => b.setAttribute('aria-pressed', String(b.dataset.filter === filter)));
  }
  search.addEventListener('input', apply);
  buttons.forEach(b => b.addEventListener('click', () => {
    filter = b.dataset.filter;
    apply();
  }));
  document.getElementById('reset').addEventListener('click', () => {
    filter = 'all';
    search.value = '';
    apply();
    search.focus();
  });
  bar.hidden = false;
  apply();

  // Larger ROM catalogues start collapsed; the full table remains searchable and
  // visible without JavaScript. Keep the chosen expansion state when reopening.
  for (const group of document.querySelectorAll('.release-roms')) {
    const total = Number(group.dataset.setCount);
    if (total <= 7) continue;
    const table = group.querySelector('.rom-table-wrap');
    const toggle = document.createElement('button');
    toggle.type = 'button';
    toggle.className = 'button quiet rom-list-toggle';
    table.id = 'roms-' + group.closest('.game-card').id;
    toggle.setAttribute('aria-controls', table.id);
    const setOpen = open => {
      table.hidden = !open;
      toggle.setAttribute('aria-expanded', String(open));
      toggle.textContent = (open ? 'Hide ' : 'View all ') + total + ' ROM sets';
    };
    toggle.addEventListener('click', () => setOpen(table.hidden));
    table.before(toggle);
    setOpen(false);
  }

  const dialog = document.getElementById('game-info');
  if (dialog && typeof dialog.showModal === 'function') {
    const body = dialog.querySelector('.dialog-content');
    const header = document.getElementById('game-title');
    const close = dialog.querySelector('button');
    close.addEventListener('click', () => dialog.close());
    dialog.addEventListener('click', e => {
      if (e.target !== dialog) return;
      const r = dialog.getBoundingClientRect();
      if (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom) dialog.close();
    });
    for (const card of cards) {
      const details = card.querySelector('details');
      const summary = details.querySelector('summary');
      const info = details.querySelector('.dossier');
      const marquee = card.querySelector('.marquee');
      const title = card.querySelector('h3').textContent;
      const trigger = document.createElement('button');
      trigger.type = 'button';
      trigger.setAttribute('aria-label', 'Explore ' + title);
      trigger.setAttribute('aria-haspopup', 'dialog');
      marquee.append(trigger);
      summary.setAttribute('aria-label', title + ' game info');
      summary.setAttribute('aria-haspopup', 'dialog');
      function open(event) {
        event.preventDefault();
        const invoker = event.currentTarget;
        header.textContent = title;
        const banner = marquee.cloneNode(true);
        banner.querySelector('button').remove();
        body.replaceChildren(banner);
        for (const node of card.querySelectorAll('.description')) {
          body.append(node.cloneNode(true));
        }
        // Move the original gallery to preserve its load/error state.
        body.append(info);
        dialog.addEventListener('close', () => {
          details.append(info);
          body.replaceChildren();
          invoker.focus({preventScroll: true});
        }, {once:true});
        dialog.showModal();
        body.scrollTop = 0;
      }
      trigger.addEventListener('click', open);
      summary.addEventListener('click', open);
    }
  }

  const cabinet = document.querySelector('.cabinet');
  const change = cabinet.querySelector('.switch');
  const games = [
    ['Toki', 'arcade/toki.png', 'arcade/toki-play.webp'],
    ["Bonk's Adventure", 'arcade/bonkadv.jpg', 'arcade/bonkadv-play.png'],
    ['Wonder Boy in Monster Land', 'arcade/segasys12.png', 'sega-system12/wbml-gameplay.png']
  ];
  let current = 0;
  let tipTimer;
  change.hidden = false;
  change.title = 'Switch games · Original arcade images';
  change.addEventListener('click', () => {
    current = (current + 1) % games.length;
    const [game, sign, screen] = games[current];
    cabinet.querySelector('.cab-sign').setAttribute('href', 'assets/' + sign);
    cabinet.querySelector('.cab-screen').setAttribute('href', 'assets/' + screen);
    cabinet.querySelector('svg').setAttribute('aria-label', game + ' cabinet with original arcade artwork');
    change.querySelector('span').textContent = 'Now showing ' + game;
    change.classList.add('changed');
    clearTimeout(tipTimer);
    tipTimer = setTimeout(() => change.classList.remove('changed'), 1700);
  });

  // Keep the source link when an external archival photograph is unavailable.
  for (const img of document.querySelectorAll('img[src^="https://"]')) {
    const fallback = () => {
      if (img.hidden) return;
      const link = document.createElement('a');
      link.className = 'image-fallback';
      link.href = img.src;
      link.textContent = 'View original image · ' + img.alt;
      img.hidden = true;
      img.after(link);
    };
    img.addEventListener('error', fallback, {once:true});
    if (img.complete && !img.naturalWidth) fallback();
  }
})();
