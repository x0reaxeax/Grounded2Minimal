(async () => {
  const ids = ["BossKeyTarantula","BossKeyCentipede","BossKeyLizard","KeyLimeChunk","KeyLimeSeed","Key_StatueLab","Key_AbyssLab","KeyIceCart","KeyCoaltanaMats","KeyZiplineAscender"];
  const out = [];
  let i = 0;
  async function worker() {
    while (i < ids.length) {
      const idx = i++;
      const id = ids[idx];
      try {
        const res = await fetch('https://metaforge.app/grounded-2/database/key-item/' + id);
        const html = await res.text();
        const h1 = (html.match(/<h1[^>]*>([^<]+)<\/h1>/i) || [])[1] || '';
        const title = (html.match(/<title>([^|<]+)/i) || [])[1] || '';
        const icon = (html.match(/static\.metaforge\.app\/grounded2\/icons\/items\/([^\"\?]+\.png)/i) || [])[1] || '';
        const catM = html.match(/Category:<\/[^>]*>\s*<[^>]*>\s*([^<]+)/i) || html.match(/>Category:<\/t[dh]>\s*<t[dh][^>]*>\s*([^<]+)/i);
        const subM = html.match(/Subcategory:<\/[^>]*>\s*<[^>]*>\s*([^<]+)/i) || html.match(/>Subcategory:<\/t[dh]>\s*<t[dh][^>]*>\s*([^<]+)/i);
        // table rows
        const rows = [...html.matchAll(/<tr[^>]*>\s*<t[dh][^>]*>([^<]+)<\/t[dh]>\s*<t[dh][^>]*>([^<]*)<\/t[dh]>/gi)].map(m => [m[1].trim(), m[2].trim()]);
        const cat = (rows.find(r => /category/i.test(r[0]) && !/sub/i.test(r[0])) || [])[1] || '';
        const sub = (rows.find(r => /subcategory/i.test(r[0])) || [])[1] || '';
        let name = (h1 || title).replace(/\s+-\s+Key Items.*$/i,'').trim();
        const bad = !res.ok || /Grounded 2 (Key Items )?Database/i.test(name) || /not found|404/i.test(name);
        out[idx] = {id, name: bad?'':name, icon: bad?'':icon, cat, sub, ok:!bad, status:res.status};
      } catch(e) { out[idx]={id, ok:false, err:String(e)}; }
    }
  }
  await Promise.all([worker(), worker(), worker()]);
  return JSON.stringify(out);
})()
