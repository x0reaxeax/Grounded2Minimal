(async () => {
  const maxPages = 10;
  const seen = new Map();
  for (let page = 1; page <= maxPages; page++) {
    const url = 'https://metaforge.app/grounded-2/database/key-item/page/' + page + '?sub=landmarks';
    const res = await fetch(url, { credentials: 'omit' });
    if (!res.ok) break;
    const html = await res.text();
    const re = /href="\/grounded-2\/database\/key-item\/([A-Za-z0-9_]+)"/g;
    let m, hits = 0;
    const idsOnPage = [];
    while ((m = re.exec(html))) {
      idsOnPage.push({ id: m[1], index: m.index });
    }
    const uniq = [];
    const seenLocal = new Set();
    for (const x of idsOnPage) {
      if (seenLocal.has(x.id) || x.id === 'page') continue;
      seenLocal.add(x.id);
      uniq.push(x);
    }
    for (const { id, index } of uniq) {
      const after = html.slice(index, index + 800);
      let name = '';
      const titleM = after.match(/title="([^"]+)"/i);
      const textM = after.match(/>\s*([^<]{2,160}?)\s*<\/a>/i);
      name = ((titleM && titleM[1]) || (textM && textM[1]) || '').replace(/\s+/g, ' ').trim();
      if (!name || /^[0-9]+$/.test(name)) continue;
      if (!seen.has(id)) seen.set(id, { id, name });
      hits++;
    }
    if (hits === 0) break;
  }
  return JSON.stringify({ count: seen.size, items: Array.from(seen.values()) });
})()
