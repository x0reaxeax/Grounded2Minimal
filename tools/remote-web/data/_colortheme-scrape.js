(async () => {
  const ids = ["ColorThemeAquatic","ColorThemeBurgl","ColorThemeClassicOminent","ColorThemeDarkMode","ColorThemeDefaultHoops","ColorThemeDefaultMax","ColorThemeDefaultPete","ColorThemeDefaultWillow","ColorThemeLCD","ColorThemeRangerStation","ColorThemeRetroMaine","ColorThemeSubjectV"];
  const out = [];
  const conc = 4;
  let i = 0;
  async function worker() {
    while (i < ids.length) {
      const idx = i++;
      const id = ids[idx];
      try {
        const res = await fetch('https://grounded2.th.gl/db/key-items/key_items_' + id);
        const html = await res.text();
        const h1 = (html.match(/<h1[^>]*>([^<]+)<\/h1>/i) || [])[1] || '';
        const title = (html.match(/<title>([^|–\-]+)/i) || [])[1] || '';
        let name = (h1 || title).replace(/\s*[–\-]\s*Key Item.*$/i,'').trim();
        // Prefer game asset icons / th.gl item images
        let icon = '';
        const iconCandidates = [];
        const re = /(?:src|content)="(https:\/\/[^"]+\.(?:png|webp|jpg)[^"]*)"/gi;
        let m;
        while ((m = re.exec(html))) iconCandidates.push(m[1]);
        // Prefer paths mentioning ColorTheme / SCAB / theme
        const preferred = iconCandidates.find(u => /ColorTheme|SCAB|theme|sca\.?b/i.test(u))
          || iconCandidates.find(u => /\/items?\//i.test(u) && !/opengraph|og-|favicon|logo/i.test(u))
          || '';
        icon = preferred;
        // Also capture relative /_next or CDN asset filenames if present
        const fileM = html.match(/ColorTheme[A-Za-z0-9_]+\.(?:png|webp)/i)
          || html.match(/ICO_[A-Za-z0-9_]*SCAB[A-Za-z0-9_]*\.(?:png|webp)/i)
          || html.match(/ICO_[A-Za-z0-9_]*Theme[A-Za-z0-9_]*\.(?:png|webp)/i);
        const fileName = fileM ? fileM[0] : '';
        const bad = !res.ok || !name || /not found|404|database/i.test(name);
        out[idx] = {id, name: bad ? '' : name, iconUrl: bad ? '' : icon, fileName, ok: !bad, status: res.status, samples: iconCandidates.slice(0,8)};
      } catch (e) {
        out[idx] = {id, name:'', iconUrl:'', ok:false, err:String(e)};
      }
    }
  }
  await Promise.all(Array.from({length: conc}, () => worker()));
  return JSON.stringify(out);
})()
