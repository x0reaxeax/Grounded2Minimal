(async () => {
  const ids = ["TechChip_Ominent_Alternate_Bridge","TechChip_Ominent_Alternate_Mountain","TechChip_Ominent_Alternate_Pond","TechChip_Ominent_Hedge","TechChip_Ominent_Pergola","TechChip_Ominent_PergolaNest","TechChip_Ominent_PinerootAnthill","TechChip_Ominent_PumpkinPatch","TechChip_Ominent_Super_BlackAnthill","TechChip_Ominent_Super_Greenhouse","TechChip_Ominent_Super_NetworkCenter","TechChip_Ominent_Super_Snackbar","TechChip_Ominent_Super_Stolen","TechChip_Ominent_Super_Waterlogged","TechChip_Ominent_ToxicAnthill"];
  const out = [];
  const conc = 5;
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
        const bad = !res.ok || /not found|404/i.test(name) || /Grounded 2 (Key Items )?Database/i.test(name) || /Optical Disks Database/i.test(name);
        out[idx] = {id, name: bad ? '' : name, icon: bad ? '' : icon, ok: !bad, status: res.status};
      } catch (e) {
        out[idx] = {id, name:'', icon:'', ok:false, err:String(e)};
      }
    }
  }
  await Promise.all(Array.from({length: conc}, () => worker()));
  return JSON.stringify(out);
})()
