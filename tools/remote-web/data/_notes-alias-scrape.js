(async () => {
  const ids = ["NoteBlackAnthill1","NoteBlackAnthill2","NoteBlackAnthillV","NoteLizardLore","NoteWoollyAphids"];
  const out = [];
  for (const id of ids) {
    try {
      const res = await fetch('https://metaforge.app/grounded-2/database/key-item/' + id);
      const html = await res.text();
      const h1 = (html.match(/<h1[^>]*>([^<]+)<\/h1>/i) || [])[1] || '';
      const title = (html.match(/<title>([^|<]+)/i) || [])[1] || '';
      const icon = (html.match(/static\.metaforge\.app\/grounded2\/icons\/items\/([^\"\?]+\.png)/i) || [])[1] || '';
      let name = (h1 || title).replace(/\s+-\s+Key Items.*$/i,'').trim();
      const bad = !res.ok || /Grounded 2 (Key Items )?Database/i.test(name) || /Notes Database/i.test(name);
      out.push({id, name: bad ? '' : name, icon: bad ? '' : icon, ok: !bad, status: res.status});
    } catch (e) {
      out.push({id, name:'', icon:'', ok:false, err:String(e)});
    }
  }
  return JSON.stringify(out);
})()
