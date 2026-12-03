(async () => {
  const ids = ["ColorThemeAquatic","ColorThemeBurgl","ColorThemeClassicOminent","ColorThemeDarkMode","ColorThemeDefaultHoops","ColorThemeDefaultMax","ColorThemeDefaultPete","ColorThemeDefaultWillow","ColorThemeLCD","ColorThemeRangerStation","ColorThemeRetroMaine","ColorThemeSubjectV","Aquamarine"];
  const out = [];
  const conc = 4;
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
        let name = (h1 || title).replace(/\s+-\s+Key Items.*$/i,'').trim();
        const bad = !res.ok || /Grounded 2 (Key Items )?Database/i.test(name) || /not found|404/i.test(name);
        out[idx] = {id, name: bad ? '' : name, icon: bad ? '' : icon, ok: !bad, status: res.status};
      } catch (e) {
        out[idx] = {id, name:'', icon:'', ok:false, err:String(e)};
      }
    }
  }
  await Promise.all(Array.from({length: conc}, () => worker()));
  return JSON.stringify(out);
})()
