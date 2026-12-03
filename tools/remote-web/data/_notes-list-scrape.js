(async () => {
  const maxPages = 10;
  const seen = new Map();
  for (let page = 1; page <= maxPages; page++) {
    const url = 'https://metaforge.app/grounded-2/database/key-item/page/' + page + '?sub=notes';
    const res = await fetch(url, { credentials: 'omit' });
    if (!res.ok) break;
    const html = await res.text();
    // Match each key-item link with optional nearby icon and capture link text
    const re = /href="\/grounded-2\/database\/key-item\/([A-Za-z0-9_]+)"/g;
    let m, hits = 0;
    const idsOnPage = [];
    while ((m = re.exec(html))) {
      const id = m[1];
      if (id === 'page') continue;
      idsOnPage.push({ id, index: m.index });
    }
    // unique preserve order
    const uniq = [];
    const seenLocal = new Set();
    for (const x of idsOnPage) {
      if (seenLocal.has(x.id)) continue;
      seenLocal.add(x.id);
      uniq.push(x);
    }
    for (const { id, index } of uniq) {
      const slice = html.slice(Math.max(0, index - 400), index + 500);
      const iconM = slice.match(/static\.metaforge\.app\/grounded2\/icons\/items\/([^\"\?]+\.png)/i);
      // Prefer title attribute or nearby text after href
      const after = html.slice(index, index + 800);
      let name = '';
      const titleM = after.match(/title="([^"]+)"/i);
      const textM = after.match(/>\s*([^<]{2,160}?)\s*<\/a>/i);
      name = (titleM && titleM[1]) || (textM && textM[1]) || '';
      name = name.replace(/\s+/g, ' ').trim();
      if (!name || /^[0-9]+$/.test(name) || /page\/\d+/i.test(name)) continue;
      const icon = iconM ? iconM[1] : '';
      if (!seen.has(id) || (!seen.get(id).icon && icon)) {
        seen.set(id, { id, name, icon });
      }
      hits++;
    }
    if (hits === 0) break;
  }
  return JSON.stringify({ count: seen.size, items: Array.from(seen.values()) });
})()
